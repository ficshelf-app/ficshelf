import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart';

import '../exceptions.dart';
import '../models.dart';
import 'common.dart';

final _tokenRe = RegExp(r'^[A-Za-z0-9_+/=\-]+$');

/// Validates the format of an AO3 session token.
bool validateSessionToken(String token) => _tokenRe.hasMatch(token);

/// Parses AO3 HTML into [FicMetadata].
///
/// This is a pure synchronous function that works on raw HTML strings,
/// making it testable without network access.
FicMetadata parseAo3(String html, String canonicalUrl) {
  final doc = html_parser.parse(html);
  final body = doc.body;
  final text = body?.text ?? '';

  // --- Restricted / auth-required detection ---
  if (text.contains(
    'This work is only available to registered users of the Archive.',
  )) {
    throw AuthRequiredError('AO3 work requires authentication');
  }
  final loginForm = doc.querySelector('form#new_user_session');
  if (loginForm != null && text.toLowerCase().contains('restricted')) {
    throw AuthRequiredError('AO3 work requires authentication');
  }

  // --- Title ---
  final titleEl = doc.querySelector('h2.title.heading');
  final title = titleEl?.text.trim() ?? '';

  // --- Author ---
  final authorEl = doc.querySelector('a[rel="author"]');
  final author = authorEl?.text.trim() ?? 'Anonymous';

  // --- Story not found ---
  if (titleEl == null && doc.querySelector('dl.stats') == null) {
    throw StoryNotFoundError('AO3 work not found');
  }
  if (title.isEmpty) {
    throw ParseError('AO3 title missing');
  }

  // --- Stats ---
  int? wordCount;
  int? chapterCount;
  String? created;
  String? updated;
  var completed = false;

  final stats = doc.querySelector('dl.stats');
  if (stats != null) {
    final dts = stats.querySelectorAll('dt');
    final dds = stats.querySelectorAll('dd');
    for (var i = 0; i < dts.length && i < dds.length; i++) {
      final label = dts[i].text.trim();
      final value = dds[i].text.trim();

      if (label.startsWith('Words')) {
        wordCount = parseInt(value);
      } else if (label.startsWith('Chapters')) {
        final parts = value.split('/');
        chapterCount = parseInt(parts[0]);
        completed = parts.length == 2 &&
            parts[0].trim() == parts[1].trim();
      } else if (label.startsWith('Published')) {
        created = isoDate(value);
        updated ??= created;
      } else if (label.startsWith('Updated')) {
        updated = isoDate(value);
      } else if (label.startsWith('Completed')) {
        updated = isoDate(value);
      }
    }
  }

  // --- Tags ---
  final tags = doc
      .querySelectorAll('a.tag')
      .map((a) => a.text.trim())
      .toList();

  // --- Description ---
  final descEl = doc.querySelector('div.summary blockquote.userstuff');
  final description = descEl?.text.trim();

  return FicMetadata(
    title: title,
    author: author,
    url: canonicalUrl,
    wordCount: wordCount,
    chapterCount: chapterCount,
    tags: tags,
    createdDate: created,
    updatedDate: updated,
    site: Site.ao3,
    status: completed ? 'Completed' : 'Ongoing',
    description: description?.isNotEmpty == true ? description : null,
  );
}

/// Fetches an AO3 story page via [client] and parses it into [FicMetadata].
///
/// Optionally accepts a [sessionToken] for accessing restricted works.
Future<FicMetadata> fetchAo3(
  Client client,
  String url, {
  String? sessionToken,
}) async {
  final headers = <String, String>{
    'Accept':
        'text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,*/*;q=0.8',
    'Accept-Language': 'en-US,en;q=0.9',
    'Referer': 'https://archiveofourown.gay/',
    'Origin': 'https://archiveofourown.gay',
    // Note: User-Agent is NOT set — the CurlImpersonateClient browser
    // profile provides the matching UA string automatically.
  };
  if (sessionToken != null) {
    headers['Cookie'] = '_otwarchive_session=$sessionToken';
  }

  final targetUrl = '$url?view_adult=true';

  // DEBUG
  // ignore: avoid_print
  print('[ficfetch] AO3 GET $targetUrl');
  for (final entry in headers.entries) {
    final value = entry.key == 'Cookie'
        ? '${entry.value.substring(0, (entry.value.length / 4).ceil())}...'
        : entry.value;
    // ignore: avoid_print
    print('[ficfetch]   ${entry.key}: $value');
  }

  final response = await client.get(Uri.parse(targetUrl), headers: headers);

  // ignore: avoid_print
  print('[ficfetch] AO3 responded ${response.statusCode}');
  print('[ficfetch]   response headers:');
  response.headers.forEach((k, v) {
    // ignore: avoid_print
    print('[ficfetch]     $k: $v');
  });

  if (response.statusCode != 200) {
    final body = decodeBody(response);
    final preview = body.length > 1500 ? body.substring(0, 1500) : body;
    // ignore: avoid_print
    print('[ficfetch]   body preview (${body.length} bytes):');
    print(preview);
    throw FetchError('AO3 returned status ${response.statusCode}');
  }
  return parseAo3(decodeBody(response), url);
}
