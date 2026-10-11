import 'dart:convert';

import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart';

import '../exceptions.dart';
import '../models.dart';
import 'common.dart';

/// FicHub's v0 metadata endpoint. See <https://fichub.net/api>.
const fichubMetaEndpoint = 'https://fichub.net/api/v0/meta';

/// FicHub's v0 epub endpoint.
const fichubEpubEndpoint = 'https://fichub.net/api/v0/epub';

/// Base URL for resolving relative FicHub download paths.
const fichubBaseUrl = 'https://fichub.net';

/// Default `User-Agent` sent to FicHub.
///
/// FicHub's API docs ask callers to identify themselves and to include contact
/// information. Applications should pass their own via [fetchFichub]'s
/// `userAgent` (or `FicfetchClient.fetchMetadata`'s `fichubUserAgent`)
/// rather than leaving this generic package default in place.
const defaultFichubUserAgent = 'ficfetch (+https://pub.dev/packages/ficfetch)';

/// The sites FicHub is able to resolve.
///
/// FicHub indexes far more sources than ficfetch has adapters for, so this is
/// deliberately **not** a gate. ficfetch's [normalizeUrl] is the only thing
/// that decides which URLs reach here; whatever it accepts, FicHub is asked
/// about.
///
/// An earlier version of this file excluded SIYE on the basis of a single
/// probe that returned `err: -1, ret: 1`, read as "FicHub has no SIYE
/// adapter". That was wrong: the same story probed as
/// `https://www.siye.co.uk/...` returns `ret: 2`, which is the code for
/// "understood the source, could not produce the fic" — not "no such source".
/// One sample cannot establish the absence of a source, especially from a
/// field whose success case is the *absence* of a key.
List<Site> get fichubKnownSites => const [Site.ao3, Site.ffn, Site.siye];

/// Fetches metadata for [url] from FicHub and maps it onto [FicMetadata].
///
/// [canonicalUrl] is the ficfetch-normalised URL and is what lands in
/// [FicMetadata.source] — FicHub's own `source` echo is *not* used, because it
/// comes back decorated (`?view_adult=true` on AO3, a slug on FFN) and is not
/// the canonical form ficfetch promises its callers.
///
/// [site] is likewise taken from the caller's normalised URL rather than from
/// FicHub, so a mislabelled response cannot silently relabel the story.
///
/// Throws [FetchError] for every failure *except* a confirmed "this fic does
/// not exist", which is the one case FicHub can answer definitively. See
/// [parseFichub] for the details of that split.
Future<FicMetadata> fetchFichub(
  Client client,
  String url, {
  required String canonicalUrl,
  required Site site,
  String? userAgent,
}) async {
  final response = await retryWithBackoff(
    () => client.get(
      Uri.parse(fichubMetaEndpoint).replace(queryParameters: {'q': url}),
      headers: {
        'Accept': 'application/json',
        'User-Agent': userAgent ?? defaultFichubUserAgent,
      },
    ),
  );

  final body = decodeBody(response);
  if (response.statusCode != 200) {
    throw FetchError(
      isRateLimited(response)
          ? 'FicHub rate limited the request (HTTP 429). Retry later.'
          : 'FicHub returned status ${response.statusCode}',
    );
  }

  final Object? decoded;
  try {
    decoded = jsonDecode(body);
  } on FormatException {
    // A non-JSON body is an upstream fault, not a statement about the story.
    throw FetchError('FicHub returned a non-JSON body');
  }
  if (decoded is! Map<String, dynamic>) {
    throw FetchError(
      'FicHub returned a JSON ${decoded.runtimeType}, not an object',
    );
  }

  return parseFichub(decoded, canonicalUrl: canonicalUrl, site: site);
}

/// Fetches an EPUB for [url] from FicHub and returns a [FicEpub].
Future<FicEpub> fetchFichubEpub(
  Client client,
  String url, {
  required String canonicalUrl,
  required Site site,
  String? userAgent,
}) async {
  final response = await retryWithBackoff(
    () => client.get(
      Uri.parse(fichubEpubEndpoint).replace(queryParameters: {'q': url}),
      headers: {
        'Accept': 'application/json',
        'User-Agent': userAgent ?? defaultFichubUserAgent,
      },
    ),
  );

  final body = decodeBody(response);
  if (response.statusCode != 200) {
    throw FetchError(
      isRateLimited(response)
          ? 'FicHub rate limited the request (HTTP 429). Retry later.'
          : 'FicHub returned status ${response.statusCode}',
    );
  }

  final Object? decoded;
  try {
    decoded = jsonDecode(body);
  } on FormatException {
    throw FetchError('FicHub returned a non-JSON body');
  }
  if (decoded is! Map<String, dynamic>) {
    throw FetchError(
      'FicHub returned a JSON ${decoded.runtimeType}, not an object',
    );
  }

  final parsed = parseFichubEpub(
    decoded,
    canonicalUrl: canonicalUrl,
    site: site,
  );
  final downloadUri = Uri.parse(fichubBaseUrl).resolve(parsed.epubUrl);

  final fileResponse = await retryWithBackoff(
    () => client.get(
      downloadUri,
      headers: {'User-Agent': userAgent ?? defaultFichubUserAgent},
    ),
  );

  if (fileResponse.statusCode != 200) {
    throw FetchError(
      isRateLimited(fileResponse)
          ? 'FicHub rate limited the EPUB download (HTTP 429). Retry later.'
          : 'FicHub returned status ${fileResponse.statusCode} downloading EPUB',
    );
  }

  return FicEpub(
    bytes: fileResponse.bodyBytes,
    fileName: parsed.fileName,
    metadata: parsed.metadata,
  );
}

/// Maps a decoded FicHub `/api/v0/epub` payload onto EPUB details.
({String epubUrl, String fileName, FicMetadata? metadata}) parseFichubEpub(
  Map<String, dynamic> json, {
  required String canonicalUrl,
  required Site site,
}) {
  final err = json['err'];
  if (err != null && err != 0) {
    throw FetchError(
      'FicHub could not produce this fic '
      '(err $err, ret ${json['ret']}): ${json['msg'] ?? 'no message'}',
    );
  }

  final epubUrl =
      json['epub_url']?.toString() ??
      (json['urls'] is Map ? json['urls']['epub']?.toString() : null);
  if (epubUrl == null || epubUrl.isEmpty) {
    throw FetchError('FicHub response missing epub_url');
  }

  FicMetadata? metadata;
  final rawMeta = json['meta'];
  if (rawMeta is Map<String, dynamic>) {
    try {
      metadata = parseFichub(rawMeta, canonicalUrl: canonicalUrl, site: site);
    } catch (_) {}
  }

  String fileName;
  if (metadata != null &&
      metadata.title.isNotEmpty &&
      metadata.author.isNotEmpty) {
    fileName =
        '${_sanitizeFilename(metadata.title)} - ${_sanitizeFilename(metadata.author)}.epub';
  } else if (json['slug'] != null &&
      json['slug'].toString().trim().isNotEmpty) {
    fileName = '${_sanitizeFilename(json['slug'].toString().trim())}.epub';
  } else {
    final path = Uri.tryParse(epubUrl)?.pathSegments.lastOrNull;
    fileName = path != null && path.isNotEmpty
        ? _sanitizeFilename(path)
        : 'fic.epub';
  }
  if (!fileName.toLowerCase().endsWith('.epub')) {
    fileName = '$fileName.epub';
  }

  return (epubUrl: epubUrl, fileName: fileName, metadata: metadata);
}

String _sanitizeFilename(String input) {
  return input
      .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

/// Maps a decoded FicHub `/api/v0/meta` payload onto [FicMetadata].
///
/// Pure and synchronous, so it is directly testable from a fixture.
///
/// ## Error mapping
///
/// FicHub reports *every* failure as HTTP 200 with an `err` field, so the
/// status code alone proves nothing.
///
/// Every failure becomes a [FetchError], including the `ret: 2` case that
/// reads most like a not-found. That restraint is deliberate and evidence
/// based: on 2026-10-03 a **live** SIYE story (`sid=130812`, HTTP 200 served
/// in 375 ms) came back from FicHub as `err: -1, ret: 2, msg: "unable to
/// find fic"`. FicHub evidently does not fetch SIYE on demand the way it
/// does for AO3 and FFN, so `ret: 2` means "I could not produce this fic",
/// not "this fic does not exist".
///
/// Reporting that as a [StoryNotFoundError] would tell a caller to cache
/// away a story that is still up — the exact failure this library was built
/// to avoid. Being unable to produce a fic is a fetch failure, and a
/// [FetchError] also sorts below a definitive answer in the race, so a real
/// [StoryNotFoundError] from a first-party parser still wins.
FicMetadata parseFichub(
  Map<String, dynamic> json, {
  required String canonicalUrl,
  required Site site,
}) {
  final err = json['err'];
  if (err != null && err != 0) {
    // Never a StoryNotFoundError — see the error-mapping notes above.
    throw FetchError(
      'FicHub could not produce this fic '
      '(err $err, ret ${json['ret']}): ${json['msg'] ?? 'no message'}',
    );
  }

  final title = json['title']?.toString().trim() ?? '';
  if (title.isEmpty) throw FetchError('FicHub response has no title');

  final author = json['author']?.toString().trim() ?? '';
  // Normalised with Map.from rather than an `is Map<String, dynamic>` test:
  // a payload arriving with dynamic keys is still perfectly usable, and a
  // silently dropped rawExtendedMeta would mean silently dropped tags.
  final extended = json['rawExtendedMeta'];
  final ext = extended is Map
      ? Map<String, dynamic>.from(extended)
      : const <String, dynamic>{};

  return FicMetadata(
    title: title,
    author: author,
    source: canonicalUrl,
    wordCount: _asInt(json['words']),
    chapterCount: _asInt(json['chapters']),
    tags: site == Site.ffn ? _ffnTags(ext) : _ao3Tags(ext),
    createdDate: _asDate(json['created']),
    updatedDate: _asDate(json['updated']),
    site: site,
    status: _asStatus(json['status']),
    description: _asText(json['description']),
  );
}

/// Coerces a JSON number-or-numeric-string to an `int`.
int? _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return parseInt(value);
  return null;
}

/// Maps ficfetch's `Completed` / `Ongoing` vocabulary onto FicHub's.
///
/// The first-party scrapers derive this the same way: anything not explicitly
/// complete is treated as ongoing.
String _asStatus(Object? value) =>
    value.toString().trim().toLowerCase() == 'complete'
    ? 'Completed'
    : 'Ongoing';

/// Narrows FicHub's `2022-03-05T19:43:19` to the `yyyy-MM-dd` that the
/// first-party parsers produce via [isoDate].
String? _asDate(Object? value) {
  final raw = value?.toString().trim();
  if (raw == null || raw.length < 10) return null;
  return isoDate(raw.substring(0, 10));
}

/// Converts FicHub's HTML blurb to plain text, matching the first-party
/// parsers, which all read `Element.text` rather than markup.
String? _asText(Object? value) {
  final raw = value?.toString().trim();
  if (raw == null || raw.isEmpty) return null;
  final text = html_parser.parseFragment(raw).text?.trim();
  return (text == null || text.isEmpty) ? null : text;
}

/// Reads a `rawExtendedMeta` field that FicHub sends as a list of strings.
List<String> _stringList(Map<String, dynamic> ext, String key) {
  final value = ext[key];
  if (value is List) {
    return value
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }
  return const [];
}

/// AO3 tags, in the order the work page renders them: category, fandom,
/// relationship, character, freeform, rating. This is exactly the set
/// `parseAo3` collects from its `a.tag` anchors.
List<String> _ao3Tags(Map<String, dynamic> ext) => [
  for (final key in const [
    'category',
    'fandom',
    'relationship',
    'character',
    'freeform',
    'rating',
  ])
    ..._stringList(ext, key),
];

/// FFN tags: genres then characters, which is the shape `parseFfn` builds.
///
/// Fandom is deliberately omitted — `parseFfn` does not put it in `tags`
/// either, and adding it here would make the two disagree.
///
/// `Hurt/Comfort` is de-slashed before splitting for the same reason
/// `parseFfn` does it: `/` separates genres, so an unsplit pair would come
/// back as two bogus genres.
List<String> _ffnTags(Map<String, dynamic> ext) {
  final genres = (ext['genres']?.toString() ?? '')
      .replaceAll('Hurt/Comfort', 'Hurt-Comfort')
      .split('/')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty);

  final characters = (ext['characters']?.toString() ?? '')
      .split(',')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty);

  return [...genres, ...characters];
}
