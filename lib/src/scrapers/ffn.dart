import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart';

import '../exceptions.dart';
import '../models.dart';
import 'common.dart';

/// Known FanFiction.net genres used to detect the genre segment
/// in the metadata line.
const ffnGenres = {
  'Adventure', 'Angst', 'Crime', 'Drama', 'Family', 'Fantasy',
  'Friendship', 'General', 'Horror', 'Humor', 'Hurt-Comfort',
  'Mystery', 'Parody', 'Poetry', 'Romance', 'Sci-Fi', 'Spiritual',
  'Supernatural', 'Suspense', 'Tragedy', 'Western',
};

const _headers = <String, String>{
  'Accept':
      'text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,*/*;q=0.8',
  'Accept-Language': 'en-US,en;q=0.9',
  'Referer': 'https://www.fanfiction.net/',
  'Origin': 'https://www.fanfiction.net',
  'Sec-Fetch-Dest': 'document',
  'Sec-Fetch-Mode': 'navigate',
  'Sec-Fetch-Site': 'none',
  'Sec-Fetch-User': '?1',
};

/// Parses FanFiction.net HTML into [FicMetadata].
///
/// This is a pure synchronous function that works on raw HTML strings.
FicMetadata parseFfn(String html, String canonicalUrl) {
  final doc = html_parser.parse(html);
  final profile = doc.querySelector('div#profile_top');
  if (profile == null) {
    throw StoryNotFoundError('FanFiction.net profile_top not found');
  }

  // --- Title ---
  final titleEl = profile.querySelector('b.xcontrast_txt');
  final title = titleEl?.text.trim() ?? '';

  // --- Author ---
  final authorEl = profile.querySelector('a.xcontrast_txt[href^="/u/"]');
  final author = authorEl?.text.trim() ?? '';

  // --- Chapter count ---
  int chapterCount;
  final chapterSelect = doc.querySelector('select[name="chapter"]');
  if (chapterSelect != null) {
    chapterCount = chapterSelect.querySelectorAll('option').length;
  } else {
    chapterCount = 1;
  }

  // --- Metadata line ---
  final gray = profile.querySelector('span.xgray.xcontrast_txt');
  var metatext = gray?.text ?? '';
  metatext = metatext.replaceAll('Hurt/Comfort', 'Hurt-Comfort');

  final status =
      metatext.contains('Status: Complete') ? 'Completed' : 'Ongoing';

  var parts = metatext.split(RegExp(r'\s+-\s+'));
  if (parts.isNotEmpty && parts[0].startsWith('Rated:')) {
    parts.removeAt(0);
  }
  if (parts.isNotEmpty) {
    parts.removeAt(0); // language
  }

  // --- Genres ---
  List<String> genres = [];
  if (parts.isNotEmpty) {
    final candidates = parts[0].split('/');
    if (candidates.every((c) => ffnGenres.contains(c.trim()))) {
      genres = candidates.map((c) => c.trim()).toList();
      parts.removeAt(0);
    }
  }

  // --- Dates ---
  final dateSpans = doc.querySelectorAll('span[data-xutime]');
  String? updated;
  String? created;
  if (dateSpans.isNotEmpty) {
    updated = isoFromTimestamp(dateSpans.first.attributes['data-xutime']);
    created = isoFromTimestamp(dateSpans.last.attributes['data-xutime']);
  }

  // --- Word count & characters/pairings ---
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

  // --- Build tags ---
  final tags = <String>[...genres];

  if (charsShips.isNotEmpty) {
    final fullText = charsShips.join(' - ');
    var tmp = fullText;
    while (tmp.contains('[')) {
      final start = tmp.indexOf('[') + 1;
      final end = tmp.indexOf(']');
      tags.add(tmp.substring(start, end).replaceAll(', ', '/'));
      tmp = tmp.substring(end + 1);
    }
    final rest = fullText.replaceAll('[', '').replaceAll(']', '');
    for (final item in rest.split(',')) {
      final trimmed = item.trim();
      if (trimmed.isNotEmpty) tags.add(trimmed);
    }
  }

  // --- Description ---
  final descEl = profile.querySelector('div[style*="margin-top:2px"]');
  final description = descEl?.text.trim();

  return FicMetadata(
    title: title,
    author: author,
    source: canonicalUrl,
    wordCount: wordCount,
    chapterCount: chapterCount,
    tags: tags,
    createdDate: created,
    updatedDate: updated,
    site: Site.ffn,
    status: status,
    description: description?.isNotEmpty == true ? description : null,
  );
}

/// Fetches a FanFiction.net story page via [client] and parses it.
///
/// Sends browser-like headers to help bypass Cloudflare and rate-limiting.
Future<FicMetadata> fetchFfn(Client client, String url) async {
  final response = await retryWithBackoff(
    () => client.get(Uri.parse(url), headers: _headers),
  );
  if (response.statusCode != 200) {
    throw FetchError(
      'FanFiction.net returned status ${response.statusCode}',
    );
  }
  return parseFfn(decodeBody(response), url);
}
