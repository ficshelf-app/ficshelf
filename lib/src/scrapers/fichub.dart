import 'dart:convert';

import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart';

import '../exceptions.dart';
import '../models.dart';
import 'common.dart';

/// FicHub's v0 metadata endpoint. See <https://fichub.net/api>.
const fichubMetaEndpoint = 'https://fichub.net/api/v0/meta';

/// Default `User-Agent` sent to FicHub.
///
/// FicHub's API docs ask callers to identify themselves and to include contact
/// information. Applications should pass their own via [fetchFichub]'s
/// `userAgent` (or `FicfetchClient.fetchMetadata`'s `fichubUserAgent`)
/// rather than leaving this generic package default in place.
const defaultFichubUserAgent = 'ficfetch (+https://pub.dev/packages/ficfetch)';

/// The sites FicHub is able to resolve.
///
/// Verified 2026-10-03 against the live API: AO3 (`sourceId` 4) and FFN
/// (`sourceId` 2) both return full metadata, while a SIYE URL comes back as
/// `err: -1, ret: 1` ("unable to find fic") because FicHub has no SIYE
/// adapter. Racing it there would spend a request to learn nothing.
bool fichubSupports(Site site) => site == Site.ao3 || site == Site.ffn;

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
    throw FetchError('FicHub returned a JSON ${decoded.runtimeType}, not an object');
  }

  return parseFichub(decoded, canonicalUrl: canonicalUrl, site: site);
}

/// Maps a decoded FicHub `/api/v0/meta` payload onto [FicMetadata].
///
/// Pure and synchronous, so it is directly testable from a fixture.
///
/// ## Error mapping
///
/// FicHub reports *every* failure as HTTP 200 with an `err` field, so status
/// code alone proves nothing. The discriminator is `ret`:
///
/// * `ret == 2` — FicHub understood the site and looked the fic up, and it is
///   not there. That is a genuine [StoryNotFoundError].
/// * `ret == 1` — FicHub could not make sense of the URL *at all* (no adapter
///   for the site, or an unsupported host).
///
/// The second case is deliberately a [FetchError], not a not-found: FicHub
/// failing to understand a URL says nothing about whether the fic exists, and
/// reporting otherwise would let a gap in a third-party adapter convince
/// ficfetch that a live story had been deleted. Anything else — a malformed
/// payload, a missing title — is likewise a [FetchError]. Only `ret == 2`
/// produces a definitive answer.
FicMetadata parseFichub(
  Map<String, dynamic> json, {
  required String canonicalUrl,
  required Site site,
}) {
  final err = json['err'];
  if (err != null && err != 0) {
    final msg = json['msg']?.toString();
    if (json['ret'] == 2) {
      throw StoryNotFoundError(
        msg == null
            ? 'FicHub reports the story does not exist'
            : 'FicHub: $msg',
      );
    }
    throw FetchError(
      msg == null
          ? 'FicHub could not resolve the URL (err $err, ret ${json['ret']})'
          : 'FicHub could not resolve the URL: $msg',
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
    value.toString().trim().toLowerCase() == 'complete' ? 'Completed' : 'Ongoing';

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
    return value.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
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
