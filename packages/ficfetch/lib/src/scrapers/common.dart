import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart';

import '../exceptions.dart';
import '../models.dart';

/// Default per-attempt timeout for a single HTTP request.
const defaultRequestTimeout = Duration(seconds: 20);

/// Strips non-digit characters and parses an integer.
int? parseInt(String? text) {
  if (text == null || text.isEmpty) return null;
  final cleaned = text.replaceAll(RegExp(r'[^\d]'), '');
  return cleaned.isEmpty ? null : int.parse(cleaned);
}

/// Converts a date string to ISO 8601 format (`yyyy-MM-dd`).
///
/// Supports input formats: `yyyy-MM-dd`, `yyyy.MM.dd`, `MM/dd/yyyy`,
/// `d MMM yyyy` (e.g. "12 Nov 2018").
String? isoDate(String? dateStr) {
  if (dateStr == null || dateStr.isEmpty) return null;
  final s = dateStr.trim();

  // Already ISO: yyyy-MM-dd
  if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s)) return s;

  // yyyy.MM.dd
  final dotMatch = RegExp(r'^(\d{4})\.(\d{2})\.(\d{2})$').firstMatch(s);
  if (dotMatch != null) {
    return '${dotMatch.group(1)}-${dotMatch.group(2)}-${dotMatch.group(3)}';
  }

  // MM/dd/yyyy
  final slashMatch = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(s);
  if (slashMatch != null) {
    return '${slashMatch.group(3)}-${slashMatch.group(1)}-${slashMatch.group(2)}';
  }

  // d MMM yyyy (e.g. "12 Nov 2018")
  final monMatch = RegExp(
    r'^(\d{1,2})\s+(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)\s+(\d{4})$',
  ).firstMatch(s);
  if (monMatch != null) {
    const months = {
      'Jan': '01',
      'Feb': '02',
      'Mar': '03',
      'Apr': '04',
      'May': '05',
      'Jun': '06',
      'Jul': '07',
      'Aug': '08',
      'Sep': '09',
      'Oct': '10',
      'Nov': '11',
      'Dec': '12',
    };
    final m = months[monMatch.group(2)];
    if (m != null) {
      return '${monMatch.group(3)}-$m-${monMatch.group(1)!.padLeft(2, '0')}';
    }
  }

  return null;
}

/// Decodes response body bytes, replacing invalid UTF-8 sequences with U+FFFD.
///
/// Some sites (e.g. SIYE) declare `charset=utf-8` but serve mixed-encoding
/// content with isolated invalid byte sequences. `allowMalformed: true`
/// keeps valid UTF-8 intact while replacing only the bad bytes, avoiding
/// both crashes and garbled text from falling back to latin1.
String decodeBody(Response response) {
  return utf8.decode(response.bodyBytes, allowMalformed: true);
}

/// Converts a Unix epoch timestamp string to a UTC ISO date string.
String? isoFromTimestamp(String? ts) {
  if (ts == null || ts.isEmpty) return null;
  final epoch = int.tryParse(ts);
  if (epoch == null) return null;
  final dt = DateTime.fromMillisecondsSinceEpoch(epoch * 1000, isUtc: true);
  return '${dt.year.toString().padLeft(4, '0')}-'
      '${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')}';
}

/// Markers that identify a Cloudflare anti-bot interstitial in a response body.
///
/// Cloudflare serves the same "Just a moment..." challenge with HTTP 403,
/// HTTP 503, **and HTTP 200**, depending on the site's configuration. The
/// status code alone is therefore not a reliable signal — the body is.
///
/// Do NOT add `challenge-platform` / `cdn-cgi/challenge-platform` here.
/// Cloudflare injects that script bundle into *every* page it serves,
/// including successful story pages, so matching it flags normal responses
/// as challenges. Verified against FFN, AO3, and SIYE fixtures.
const _challengeMarkers = <String>[
  'Just a moment...',
  'cf-browser-verify',
  '_cf_chl_opt',
  'Checking your browser',
  'Enable JavaScript and cookies',
  'Attention Required! | Cloudflare',
];

/// Returns true if [body] is a Cloudflare anti-bot interstitial.
///
/// This is deliberately body-based rather than status-based, because a
/// challenge served with HTTP 200 is indistinguishable from a real page if
/// you only look at the status code. Scrapers use this to report a block as
/// a [FetchException] instead of mislabelling it as a missing story.
///
/// A genuine 403 (for example the AO3 login wall) contains none of these
/// markers, so real errors remain distinguishable from blocks.
bool looksLikeChallenge(String body) {
  for (final marker in _challengeMarkers) {
    if (body.contains(marker)) return true;
  }
  return false;
}

/// Returns true if [response] is an HTTP 429 rate-limit response, the only
/// response worth retrying.
///
/// Unlike a Cloudflare challenge, this genuinely improves on retry: backing
/// off and asking again is the correct response to rate limiting. Replaying
/// a JS challenge does not clear it, so a retry would only hammer the origin
/// and deepen the block; callers with a fallback client should fail fast so
/// the fallback can win instead.
bool isRateLimited(Response response) => response.statusCode == 429;

/// Parses the `Retry-After` header value into a [Duration].
///
/// Handles both delta-seconds (integer) and HTTP-date formats.
/// Returns `null` if the header is missing or unparseable.
Duration? _parseRetryAfter(Response response) {
  final value = response.headers['retry-after'];
  if (value == null) return null;
  final seconds = int.tryParse(value);
  if (seconds != null) return Duration(seconds: seconds);
  final parsed = DateTime.tryParse(value);
  if (parsed != null) {
    final delta = parsed.difference(DateTime.now().toUtc());
    return delta.isNegative ? null : delta;
  }
  return null;
}

/// Retries a fetch with exponential backoff + jitter on retryable responses.
///
/// The only retryable response is HTTP 429 (see [isRateLimited]). The
/// `Retry-After` header is honoured if present, otherwise
/// exponential backoff applies. Every delay is capped at [maxDelay] so a
/// hostile `Retry-After: 3600` cannot stall a caller for an hour.
///
/// Each attempt is bounded by [timeout] (default
/// [defaultRequestTimeout]); exceeding it throws a [FetchException] rather than
/// hanging forever.
///
/// [maxRetries] defaults to 3 (4 total attempts). [baseDelay] defaults to
/// 1 second, giving ~1s, ~2s, ~4s of delay plus jitter.
Future<Response> retryWithBackoff(
  Future<Response> Function() fetchFn, {
  int maxRetries = 3,
  Duration baseDelay = const Duration(seconds: 1),
  Duration maxDelay = const Duration(seconds: 30),
  Duration timeout = defaultRequestTimeout,
}) async {
  final rng = Random();
  Response? lastResponse;
  for (var attempt = 0; attempt <= maxRetries; attempt++) {
    try {
      lastResponse = await fetchFn().timeout(timeout);
    } on TimeoutException {
      throw FetchException('Request timed out after ${timeout.inSeconds}s');
    }
    if (!isRateLimited(lastResponse)) return lastResponse;
    if (attempt < maxRetries) {
      // Honour Retry-After header if present, otherwise use exponential backoff.
      final retryAfter = _parseRetryAfter(lastResponse);
      var delay =
          retryAfter ??
          baseDelay * (1 << attempt) +
              Duration(milliseconds: rng.nextInt(1000));
      if (delay > maxDelay) delay = maxDelay;
      await Future.delayed(delay);
    }
  }
  return lastResponse!;
}

/// Extracts a named cookie value from a Cookie or Set-Cookie header string.
String? extractCookie(String cookie, String name) {
  final m = RegExp('$name=([^;]+)').firstMatch(cookie);
  return m?.group(1);
}

/// Replaces characters that are unsafe in file names and collapses whitespace.
String sanitizeFilename(String input) {
  return input
      .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

String withoutTrailingSlash(String url) =>
    url.endsWith('/') ? url.substring(0, url.length - 1) : url;

const _blockTags = {'p', 'div', 'blockquote', 'ul', 'ol', 'li'};

final _whitespaceRun = RegExp(r'\s+');
final _spacesAroundNewline = RegExp(r' *\n *');
final _blankLineRun = RegExp(r'\n{3,}');

/// Plain text of [node] with markup dropped and line breaks kept: `<br>`
/// becomes a newline and block elements become paragraphs.
String? htmlToText(Node? node) {
  if (node == null) return null;
  final out = StringBuffer();
  void walk(Node n) {
    switch (n) {
      case Text(:final data):
        out.write(data.replaceAll(_whitespaceRun, ' '));
      case Element(localName: 'br'):
        out.write('\n');
      case Element(:final localName) when _blockTags.contains(localName):
        out.write('\n\n');
        n.nodes.forEach(walk);
        out.write('\n\n');
      default:
        n.nodes.forEach(walk);
    }
  }

  walk(node);
  return out
      .toString()
      .replaceAll(_spacesAroundNewline, '\n')
      .replaceAll(_blankLineRun, '\n\n')
      .trim();
}

/// Plain text of [text], which may hold HTML: markup is dropped, entities
/// are decoded, and its own line breaks are kept.
String plainText(String text) =>
    htmlToText(html_parser.parseFragment(text.replaceAll('\n', '<br>')))!;

const htmlAccept =
    'text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,*/*;q=0.8';

const navigationHeaders = <String, String>{
  'Sec-Fetch-Dest': 'document',
  'Sec-Fetch-Mode': 'navigate',
  'Sec-Fetch-Site': 'none',
  'Sec-Fetch-User': '?1',
};

bool neverCancelled() => false;

extension NullIfEmpty on String? {
  String? get nullIfEmpty => this?.isNotEmpty == true ? this : null;
}

/// GETs [uri] with retry and throws a [FetchException] naming who refused on any
/// non-200 response: [site], or FicHub when there is none.
Future<Response> getOrThrow(
  Client client,
  Uri uri, {
  Site? site,
  Map<String, String>? headers,
  Duration timeout = defaultRequestTimeout,
}) async {
  final response = await retryWithBackoff(
    () => client.get(uri, headers: headers),
    timeout: timeout,
  );
  final status = response.statusCode;
  if (status == 200) return response;

  final who = switch (site) {
    Site.ao3 => 'AO3',
    Site.ffn => 'FanFiction.net',
    Site.siye => 'SIYE',
    Site.wattpad => 'Wattpad',
    null => 'FicHub',
  };
  throw FetchException(
    looksLikeChallenge(decodeBody(response))
        ? '$who blocked the request with an anti-bot challenge '
              '(HTTP $status). Retry, or use a client that impersonates a '
              'browser TLS fingerprint.'
        : isRateLimited(response)
        ? '$who rate limited the request (HTTP 429). Retry later.'
        : '$who returned status $status',
    statusCode: status,
    site: site,
    fichub: site == null,
  );
}
