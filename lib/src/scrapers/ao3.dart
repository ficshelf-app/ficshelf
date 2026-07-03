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

  // --- Adult content warning detection ---
  // When AO3 shows the "proceed to adult content" interstitial, the full
  // work-page markup isn't present. Instead, the work blurb inside
  // <li class="work blurb group"> contains all the metadata we need.
  final isAdultWarning = doc.querySelector('p.caution.notice') != null;

  // --- Title ---
  String title;
  if (isAdultWarning) {
    final blurbTitle = doc.querySelector('li.work.blurb h4.heading a');
    title = blurbTitle?.text.trim() ?? '';
  } else {
    final titleEl = doc.querySelector('h2.title.heading');
    title = titleEl?.text.trim() ?? '';
  }

  // --- Author ---
  final authorEl = doc.querySelector('a[rel="author"]');
  final author = authorEl?.text.trim() ?? 'Anonymous';

  // --- Story not found ---
  if (!isAdultWarning &&
      title.isEmpty &&
      doc.querySelector('dl.stats') == null) {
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
        completed = parts.length == 2 && parts[0].trim() == parts[1].trim();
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

  // On the adult warning page, dl.stats doesn't include dates.
  // Fall back to the blurb's p.datetime for the publication date.
  if (isAdultWarning && created == null) {
    final dateTimeEl = doc.querySelector('li.work.blurb p.datetime');
    if (dateTimeEl != null) {
      created = isoDate(dateTimeEl.text.trim());
      updated ??= created;
    }
  }

  // --- Tags ---
  final tags = doc.querySelectorAll('a.tag').map((a) => a.text.trim()).toList();

  // --- Description ---
  // Try the full-work-page selector first, then the blurb selector.
  final descEl =
      doc.querySelector('div.summary blockquote.userstuff') ??
      doc.querySelector('li.work.blurb blockquote.userstuff.summary');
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
    'Referer': 'https://archiveofourown.org/',
    'Origin': 'https://archiveofourown.org',
    'Sec-Fetch-Dest': 'document',
    'Sec-Fetch-Mode': 'navigate',
    'Sec-Fetch-Site': 'none',
    'Sec-Fetch-User': '?1',
    'Cookie': 'accepted_tos=20241119',
  };
  if (sessionToken != null) {
    headers['Cookie'] =
        'accepted_tos=20241119; _otwarchive_session=$sessionToken';
  }

  final targetUrl = '$url?view_adult=true';

  final response = await retryWithBackoff(
    () => client.get(Uri.parse(targetUrl), headers: headers),
  );

  if (response.statusCode != 200) {
    throw FetchError('AO3 returned status ${response.statusCode}');
  }
  return parseAo3(decodeBody(response), url);
}
