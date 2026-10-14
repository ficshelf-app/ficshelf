import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart';

import '../exceptions.dart';
import '../models.dart';
import '../proxy_client.dart';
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

  if (text.contains(
    'This work is only available to registered users of the Archive.',
  )) {
    throw AuthRequiredError('AO3 work requires authentication');
  }
  final loginForm = doc.querySelector('form#new_user_session');
  if (loginForm != null && text.toLowerCase().contains('restricted')) {
    throw AuthRequiredError('AO3 work requires authentication');
  }

  // When AO3 shows the "proceed to adult content" interstitial, the full
  // work-page markup isn't present. Instead, the work blurb inside
  // <li class="work blurb group"> contains all the metadata we need.
  final isAdultWarning = doc.querySelector('p.caution.notice') != null;

  String title;
  if (isAdultWarning) {
    final blurbTitle = doc.querySelector('li.work.blurb h4.heading a');
    title = blurbTitle?.text.trim() ?? '';
  } else {
    final titleEl = doc.querySelector('h2.title.heading');
    title = titleEl?.text.trim() ?? '';
  }

  final authorEl = doc.querySelector('a[rel="author"]');
  final author = authorEl?.text.trim() ?? 'Anonymous';

  if (!isAdultWarning &&
      title.isEmpty &&
      doc.querySelector('dl.stats') == null) {
    throw StoryNotFoundError('AO3 work not found');
  }
  if (title.isEmpty) {
    throw ParseError('AO3 title missing');
  }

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

  final tags = doc.querySelectorAll('a.tag').map((a) => a.text.trim()).toList();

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

Future<String> _fetchAo3Html(
  Client client,
  String url, {
  required String query,
  String? sessionToken,
  Duration timeout = defaultRequestTimeout,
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

  final response = await retryWithBackoff(
    () => client.get(Uri.parse('$url?$query'), headers: headers),
    timeout: timeout,
  );

  if (response.statusCode != 200) {
    throw FetchError('AO3 returned status ${response.statusCode}');
  }
  return decodeBody(response);
}

/// Fetches an AO3 story page via [client] and parses it into [FicMetadata].
///
/// Optionally accepts a [sessionToken] for accessing restricted works.
Future<FicMetadata> fetchAo3(
  Client client,
  String url, {
  String? sessionToken,
}) async => parseAo3(
  await _fetchAo3Html(
    client,
    url,
    query: 'view_adult=true',
    sessionToken: sessionToken,
  ),
  url,
);

/// Parses a full-work AO3 page (`view_full_work=true`) into [FicContent].
///
/// Multi-chapter works carry one `div.chapter` per chapter under `#chapters`;
/// a single-chapter work puts its `div.userstuff` there directly.
FicContent parseAo3Content(String html, String canonicalUrl) {
  final metadata = parseAo3(html, canonicalUrl);
  final doc = html_parser.parse(html);

  Chapter chapterFrom(int index, String title, Element? body) {
    body?.querySelector('h3.landmark')?.remove();
    return Chapter(
      index: index,
      title: title,
      html: body?.innerHtml.trim() ?? '',
    );
  }

  final chapterEls = doc.querySelectorAll(
    '#chapters div.chapter[id^="chapter-"]',
  );
  final chapters = chapterEls.isNotEmpty
      ? [
          for (final (i, el) in chapterEls.indexed)
            chapterFrom(
              i + 1,
              el
                      .querySelector('h3.title')
                      ?.text
                      .replaceAll(RegExp(r'\s+'), ' ')
                      .trim() ??
                  'Chapter ${i + 1}',
              el.querySelector('div.userstuff'),
            ),
        ]
      : [
          chapterFrom(
            1,
            metadata.title,
            doc.querySelector('#chapters > div.userstuff'),
          ),
        ];

  if (chapters.every((c) => c.html.trim().isEmpty)) {
    throw ParseError('AO3 work text not found');
  }
  return FicContent(metadata: metadata, chapters: chapters);
}

/// Fetches every chapter of an AO3 work in one request.
///
/// Optionally accepts a [sessionToken] for accessing restricted works.
Future<FicContent> fetchAo3Content(
  Client client,
  String url, {
  String? sessionToken,
}) async => parseAo3Content(
  await _fetchAo3Html(
    client,
    url,
    query: 'view_adult=true&view_full_work=true',
    sessionToken: sessionToken,
    timeout: const Duration(seconds: 60),
  ),
  url,
);

/// Extracts the CSRF authenticity token from AO3 login page HTML.
String? extractAo3CsrfToken(String html) {
  final doc = html_parser.parse(html);
  final tokenInput =
      doc.querySelector(
        'form#new_user_session input[name="authenticity_token"]',
      ) ??
      doc.querySelector('input[name="authenticity_token"]') ??
      doc.querySelector('meta[name="csrf-token"]');
  return tokenInput?.attributes['value'] ?? tokenInput?.attributes['content'];
}

/// Authenticates against AO3 using credentials and returns the active [Ao3AuthSession].
///
/// If [client] is a [FicfetchProxyClient], the login request is routed through
/// the proxy server to avoid CORS restrictions on web.
///
/// Throws [AuthFailedError] if credentials are invalid or login fails.
/// Throws [FetchError] on network, rate limiting, or server errors.
/// Throws [ParseError] if the login page markup cannot be parsed.
Future<Ao3AuthSession> loginAo3(
  Client client, {
  required String username,
  required String password,
  bool rememberMe = true,
}) async {
  if (client is FicfetchProxyClient) {
    return client.loginAo3(
      username: username,
      password: password,
      rememberMe: rememberMe,
    );
  }

  final getHeaders = <String, String>{
    'Accept':
        'text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,*/*;q=0.8',
    'Accept-Language': 'en-US,en;q=0.9',
    'Referer': 'https://archiveofourown.org/',
    'Cookie': 'accepted_tos=20241119',
  };

  final getResponse = await retryWithBackoff(
    () => client.get(
      Uri.parse('https://archiveofourown.org/users/login'),
      headers: getHeaders,
    ),
  );

  if (getResponse.statusCode != 200) {
    throw FetchError(
      'AO3 login page returned status ${getResponse.statusCode}',
    );
  }

  final getHtml = decodeBody(getResponse);
  final authenticityToken = extractAo3CsrfToken(getHtml);
  if (authenticityToken == null || authenticityToken.isEmpty) {
    throw ParseError('Unable to find AO3 login authenticity token');
  }

  final doc = html_parser.parse(getHtml);
  final loginForm = doc.querySelector('form#new_user_session');
  final formAction = loginForm?.attributes['action'];
  final postUri = formAction != null
      ? Uri.parse('https://archiveofourown.org').resolve(formAction)
      : Uri.parse('https://archiveofourown.org/users/login');

  final getSetCookie = getResponse.headers['set-cookie'];
  final initialSession = getSetCookie != null
      ? extractCookie(getSetCookie, '_otwarchive_session')
      : null;

  final postCookies = <String>['accepted_tos=20241119'];
  if (initialSession != null) {
    postCookies.add('_otwarchive_session=$initialSession');
  }

  final postHeaders = <String, String>{
    'Accept':
        'text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,*/*;q=0.8',
    'Accept-Language': 'en-US,en;q=0.9',
    'Origin': 'https://archiveofourown.org',
    'Referer': 'https://archiveofourown.org/users/login',
    'Cookie': postCookies.join('; '),
  };

  final postBody = {
    'authenticity_token': authenticityToken,
    'user[login]': username,
    'user[password]': password,
    if (rememberMe) 'user[remember_me]': '1',
    'commit': 'Log In',
  };

  final request = Request('POST', postUri)
    ..headers.addAll(postHeaders)
    ..bodyFields = postBody
    ..followRedirects = false;

  final streamedResponse = await client.send(request);
  final response = await Response.fromStream(streamedResponse);

  final setCookie = response.headers['set-cookie'];
  final sessionToken = setCookie != null
      ? extractCookie(setCookie, '_otwarchive_session')
      : null;

  if (sessionToken != null) {
    final decodedToken = Uri.decodeComponent(sessionToken);
    var resolvedUsername = username;
    final location = response.headers['location'];
    if (location != null) {
      final userMatch = RegExp(r'/users/([^/?#]+)').firstMatch(location);
      if (userMatch != null) {
        resolvedUsername = userMatch.group(1)!;
      }
    }
    return Ao3AuthSession(
      sessionToken: decodedToken,
      username: resolvedUsername,
    );
  }

  if (response.statusCode == 429) {
    throw FetchError('AO3 rate limited login attempt (429)');
  }
  if (response.statusCode == 403) {
    throw FetchError('AO3 login request blocked (403)');
  }

  final body = decodeBody(response);
  final errorDoc = html_parser.parse(body);
  final flash = errorDoc.querySelector(
    'div.flash.error, #error, .flash.action',
  );
  final flashText = flash?.text.trim();
  if (flashText != null && flashText.isNotEmpty) {
    throw AuthFailedError(flashText);
  }

  final bodyText = errorDoc.body?.text ?? '';
  if (bodyText.contains("doesn't match our records") ||
      bodyText.contains('The password or user name you entered')) {
    throw AuthFailedError(
      "The password or user name you entered doesn't match our records",
    );
  }

  throw AuthFailedError('AO3 login failed: no session cookie returned');
}
