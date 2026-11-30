import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart';

import '../exceptions.dart';
import '../models.dart';
import 'common.dart';
import 'internal.dart';

/// The longest story, in chapters, that is scraped without a FanFiction.net
/// login. Longer ones need the app API, which fetches every chapter at once.
const ffnScrapeChapterLimit = 15;

/// Known FanFiction.net genres used to detect the genre segment
/// in the metadata line.
const ffnGenres = {
  'Adventure',
  'Angst',
  'Crime',
  'Drama',
  'Family',
  'Fantasy',
  'Friendship',
  'General',
  'Horror',
  'Humor',
  'Hurt-Comfort',
  'Mystery',
  'Parody',
  'Poetry',
  'Romance',
  'Sci-Fi',
  'Spiritual',
  'Supernatural',
  'Suspense',
  'Tragedy',
  'Western',
};

// NOTE: no `User-Agent` is set here on purpose.
//
// A TLS-impersonating client (CurlImpersonateClient, or the proxy server)
// supplies a User-Agent from its impersonation profile, and that value has
// to agree with the TLS fingerprint or the mismatch is itself a bot signal.
// Hardcoding one here would override the impersonated value.
//
// That reasoning only holds when impersonation is actually running.
// CurlImpersonateClient silently degrades to a plain package:http client on
// desktop (check `isNative`), and then supplies nothing, so requests go out
// as `Dart/x.y (dart:io)`. A plain IOClient is in the same position. Those
// callers should pass ffnDesktopUserAgent via the `headers` argument to
// [fetchFfn]; impersonating callers should not.
const _headers = <String, String>{
  'Accept': htmlAccept,
  'Accept-Language': 'en-US,en;q=0.9',
  'Referer': 'https://www.fanfiction.net/',
  'Origin': 'https://www.fanfiction.net',
  ...navigationHeaders,
};

/// A browser `User-Agent` matching the `chromeAndroid` impersonation profile
/// used by `bin/server.dart` and the CLI.
///
/// Pass this only when the underlying client does *not* impersonate: either a
/// plain `IOClient`, or a `CurlImpersonateClient` whose `isNative` is false
/// (desktop). Pairing it with an active impersonation would override that
/// client's own, correctly matched, User-Agent.
const ffnDesktopUserAgent =
    'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 '
    '(KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36';

/// Site tagline, present on every FanFiction.net page shell.
///
/// Used to confirm that a response really is an FFN page before reporting a
/// story as missing. If FFN ever changes this string, deleted stories fall
/// back to [ParseError] rather than being wrongly reported as found.
const _siteShellMarker = 'unleash your imagination';

/// Parses FanFiction.net HTML into [FicMetadata].
///
/// This is a pure synchronous function that works on raw HTML strings.
///
/// Distinguishes three failure modes, which are otherwise indistinguishable
/// because all three produce a page with no story markup:
///  * a Cloudflare challenge  -> [FetchError] (blocked, story exists)
///  * a deleted/missing story -> [StoryNotFoundError]
///  * anything else           -> [ParseError]
FicMetadata parseFfn(String html, String canonicalUrl) {
  // A challenge body carries no story markup. Checking it first is what stops
  // a live story from being reported as "not found" — see [looksLikeChallenge].
  if (looksLikeChallenge(html)) {
    throw FetchError(
      'FanFiction.net returned an anti-bot challenge instead of the story. '
      'Retry, or use a client that impersonates a browser TLS fingerprint.',
    );
  }

  final doc = html_parser.parse(html);
  final profile = doc.querySelector('div#profile_top');
  if (profile == null) {
    // FFN serves its standard page shell with HTTP 200 for unknown or
    // deleted story ids, so this shape genuinely means "no such story".
    if (html.contains(_siteShellMarker)) {
      throw StoryNotFoundError('FanFiction.net story not found');
    }
    throw ParseError(
      'FanFiction.net page did not contain story metadata '
      '(no #profile_top, and the page is not an FFN shell)',
    );
  }

  final titleEl = profile.querySelector('b.xcontrast_txt');
  final title = titleEl?.text.trim() ?? '';

  final authorEl = profile.querySelector('a.xcontrast_txt[href^="/u/"]');
  final author = authorEl?.text.trim() ?? '';

  int chapterCount;
  final chapterSelect = doc.querySelector('select[name="chapter"]');
  if (chapterSelect != null) {
    chapterCount = chapterSelect.querySelectorAll('option').length;
  } else {
    chapterCount = 1;
  }

  final gray = profile.querySelector('span.xgray.xcontrast_txt');
  var metatext = gray?.text ?? '';
  metatext = metatext.replaceAll('Hurt/Comfort', 'Hurt-Comfort');

  final status = metatext.contains('Status: Complete')
      ? 'Completed'
      : 'Ongoing';

  var parts = metatext.split(RegExp(r'\s+-\s+'));
  if (parts.isNotEmpty && parts[0].startsWith('Rated:')) {
    parts.removeAt(0);
  }
  if (parts.isNotEmpty) {
    parts.removeAt(0); // language
  }

  final hasGenres =
      parts.isNotEmpty &&
      parts[0].split('/').every((c) => ffnGenres.contains(c.trim()));
  if (hasGenres) {
    parts.removeAt(0);
  }

  final dateSpans = doc.querySelectorAll('span[data-xutime]');
  String? updated;
  String? created;
  if (dateSpans.isNotEmpty) {
    updated = isoFromTimestamp(dateSpans.first.attributes['data-xutime']);
    created = isoFromTimestamp(dateSpans.last.attributes['data-xutime']);
  }

  int? wordCount;
  List<String> charsShips = [];

  for (final token in parts) {
    if (token.contains(':')) {
      final colonIdx = token.indexOf(':');
      final key = token.substring(0, colonIdx).trim();
      final value = token.substring(colonIdx + 1).trim();
      if (key == 'Words') {
        wordCount = parseInt(value);
      }
      continue;
    }
    charsShips.add(token.trim());
  }

  final (:characters, :pairings) = splitFfnCharacters(charsShips.join(' - '));

  final tags = [..._fandoms(doc), ...characters];

  final descEl = profile.querySelector('div[style*="margin-top:2px"]');
  final description = htmlToText(descEl);

  return FicMetadata(
    title: title,
    author: author,
    source: canonicalUrl,
    wordCount: wordCount,
    chapterCount: chapterCount,
    tags: tags,
    pairings: pairings,
    createdDate: created,
    updatedDate: updated,
    site: Site.ffn,
    status: status,
    description: description.nullIfEmpty,
  );
}

final _bracketedPairing = RegExp(r'\[([^\]]*)\]');

List<String> _commaNames(String text) => [
  for (final name in text.split(','))
    if (name.trim().isNotEmpty) name.trim(),
];

/// Splits FFN's character line (`[Harry P., Ginny W.] Ron W.`) into the flat
/// character list and the pairings, where FFN marks a pairing with brackets.
///
/// Members of a pairing are also characters, as in the app API.
({List<String> characters, List<String> pairings}) splitFfnCharacters(
  String text,
) => (
  characters: _commaNames(text.replaceAll(RegExp(r'[\[\]]'), ',')),
  pairings: [
    for (final group in _bracketedPairing.allMatches(text))
      if (_commaNames(group[1]!) case final names when names.length > 1)
        names.join('/'),
  ],
);

/// The fandom named by the breadcrumb (`Books > Harry Potter`), which is what
/// the app API reports as `Category1`.
///
/// A crossover's breadcrumb (`Crossover > ...`) names both fandoms in one
/// link, with no reliable separator, so it yields none.
List<String> _fandoms(Document doc) {
  final links = doc.querySelectorAll('#pre_story_links .lc-left a');
  final isCrossover = links.firstOrNull?.attributes['href'] == '/crossovers/';
  if (links.length < 2 || isCrossover) return const [];
  return [links.last.text.trim()];
}

/// Fetches the raw HTML of a FanFiction.net page via [client].
///
/// Sends browser-like headers to help bypass Cloudflare and rate-limiting.
/// [headers] is merged over the defaults, so a caller on a non-impersonating
/// client can add a `User-Agent` — see [ffnDesktopUserAgent].
///
/// Throws [FetchError] if the site returns an error status or an anti-bot
/// challenge, or the request times out.
Future<String> fetchFfnPage(
  Client client,
  String url, {
  Map<String, String>? headers,
}) async {
  final merged = {..._headers, ...?headers};
  final response = await retryWithBackoff(
    () => client.get(Uri.parse(url), headers: merged),
  );
  final body = decodeBody(response);

  if (response.statusCode != 200) {
    throw FetchError(
      looksLikeChallenge(body)
          ? 'FanFiction.net blocked the request with an anti-bot challenge '
                '(HTTP ${response.statusCode}). Retry, or use a client that '
                'impersonates a browser TLS fingerprint.'
          : 'FanFiction.net returned status ${response.statusCode}',
      statusCode: response.statusCode,
      site: 'FanFiction.net',
    );
  }
  return body;
}

/// Fetches a FanFiction.net story page via [client] and parses it.
///
/// Throws [FetchError] if the site returns an error status, an anti-bot
/// challenge, or the request times out; and [StoryNotFoundError] only when
/// FFN confirms the story id is unknown or deleted.
Future<FicMetadata> fetchFfn(
  Client client,
  String url, {
  Map<String, String>? headers,
}) async => parseFfn(await fetchFfnPage(client, url, headers: headers), url);

final _chapterNumberPrefix = RegExp(r'^\d+\.\s*');

/// Builds the URL of chapter [chapter] from a canonical FFN story URL.
String ffnChapterUrl(String canonicalUrl, int chapter) =>
    canonicalUrl.replaceFirstMapped(
      RegExp(r'/s/(\d+)/\d+'),
      (m) => '/s/${m.group(1)}/$chapter',
    );

/// Parses one FanFiction.net chapter page into a [Chapter].
///
/// The title comes from the selected entry of the chapter `<select>`; a
/// single-chapter story has none, so [fallbackTitle] is used instead.
Chapter parseFfnChapter(
  String html,
  int index, {
  required String fallbackTitle,
}) {
  if (looksLikeChallenge(html)) {
    throw FetchError(
      'FanFiction.net returned an anti-bot challenge instead of chapter '
      '$index. Retry, or use a client that impersonates a browser TLS '
      'fingerprint.',
    );
  }
  final doc = html_parser.parse(html);
  final text = doc.querySelector('div#storytext');
  if (text == null) {
    throw ParseError('FanFiction.net chapter $index has no story text');
  }
  final selected = doc.querySelector('select[name="chapter"] option[selected]');
  return Chapter(
    index: index,
    title:
        selected?.text.trim().replaceFirst(_chapterNumberPrefix, '') ??
        fallbackTitle,
    html: text.innerHtml,
  );
}

/// Builds [FicContent] from an already-fetched first page, then fetches
/// chapters 2..n one at a time, waiting [chapterDelay] between requests.
///
/// [isCancelled] is checked before every delay and request; once it returns
/// true the crawl stops with a [FetchError], so a caller whose answer is no
/// longer needed does not keep hitting FanFiction.net. Any failing chapter
/// aborts the whole fetch rather than yielding a partial story.
Future<FicContent> fetchFfnContentFrom(
  Client client,
  String url,
  String firstPageHtml, {
  Map<String, String>? headers,
  Duration chapterDelay = const Duration(seconds: 1),
  bool Function() isCancelled = neverCancelled,
}) async {
  final metadata = parseFfn(firstPageHtml, url);
  final chapters = [
    parseFfnChapter(firstPageHtml, 1, fallbackTitle: metadata.title),
  ];
  for (var n = 2; n <= (metadata.chapterCount ?? 1); n++) {
    if (isCancelled()) throw FetchError('FanFiction.net fetch cancelled');
    await Future<void>.delayed(chapterDelay);
    if (isCancelled()) throw FetchError('FanFiction.net fetch cancelled');
    final page = await fetchFfnPage(
      client,
      ffnChapterUrl(url, n),
      headers: headers,
    );
    chapters.add(parseFfnChapter(page, n, fallbackTitle: 'Chapter $n'));
  }
  return FicContent(metadata: metadata, chapters: chapters);
}
