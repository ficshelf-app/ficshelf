import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart';

import '../exceptions.dart';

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
/// a [FetchError] instead of mislabelling it as a missing story.
///
/// A genuine 403 (for example the AO3 login wall) contains none of these
/// markers, so real errors remain distinguishable from blocks.
bool looksLikeChallenge(String body) {
  for (final marker in _challengeMarkers) {
    if (body.contains(marker)) return true;
  }
  return false;
}

/// Detects Cloudflare interstitial / challenge pages by status *and* body.
///
/// Restricted to 403/503 so that [isRetryableResponse] keeps its current
/// retry semantics; [looksLikeChallenge] covers status codes such as 200 for
/// the purpose of *classifying* a response. Retry policy for challenges is a
/// separate concern — replaying a JS challenge does not clear it.
bool isCloudflareBlock(Response response) {
  if (response.statusCode != 403 && response.statusCode != 503) return false;
  return looksLikeChallenge(decodeBody(response));
}

/// Returns true if [response] is an HTTP 429 rate-limit response.
///
/// Unlike a Cloudflare challenge, this genuinely improves on retry: backing
/// off and asking again is the correct response to rate limiting.
bool isRateLimited(Response response) => response.statusCode == 429;

/// Returns true if [response] is worth retrying.
///
/// Only HTTP 429 qualifies. Cloudflare JS challenges are deliberately **not**
/// retried: replaying an identical request does not clear a challenge, so a
/// retry loop just burns several seconds and hammers the origin, which can
/// deepen the block. Callers that have a fallback client should fail fast so
/// the fallback can win instead.
///
/// Use [isCloudflareBlock] / [looksLikeChallenge] to *classify* a challenge
/// for error reporting.
bool isRetryableResponse(Response response) => isRateLimited(response);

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
/// By default the only retryable response is HTTP 429 (see
/// [isRetryableResponse]); pass [shouldRetry] to override that policy. For
/// 429s the `Retry-After` header is honoured if present, otherwise
/// exponential backoff applies. Every delay is capped at [maxDelay] so a
/// hostile `Retry-After: 3600` cannot stall a caller for an hour.
///
/// Each attempt is bounded by [timeout] (default
/// [defaultRequestTimeout]); exceeding it throws a [FetchError] rather than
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
  bool Function(Response response)? shouldRetry,
}) async {
  final retryTest = shouldRetry ?? isRetryableResponse;
  final rng = Random();
  Response? lastResponse;
  for (var attempt = 0; attempt <= maxRetries; attempt++) {
    try {
      lastResponse = await fetchFn().timeout(timeout);
    } on TimeoutException {
      throw FetchError('Request timed out after ${timeout.inSeconds}s');
    }
    if (!retryTest(lastResponse)) return lastResponse;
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
