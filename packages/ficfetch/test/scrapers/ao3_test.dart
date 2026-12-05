import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

import 'package:ficfetch/src/exceptions.dart';
import 'package:ficfetch/src/models.dart';
import 'package:ficfetch/src/proxy_client.dart';
import 'package:ficfetch/src/scrapers/ao3.dart';

import '../test_helper.dart';

String _fixture(String name) => fixture(name);

void main() {
  const url = 'https://archiveofourown.org/works/16957743';

  test('parses AO3 fixture', () {
    final html = _fixture('ao3_16957743.html');
    final meta = parseAo3(html, url);

    expect(meta.title, 'for as long as you need us');
    expect(meta.author, 'ballerinaroy');
    expect(meta.wordCount, 5873);
    expect(meta.chapterCount, 1);
    expect(meta.createdDate, '2018-12-12');
    expect(meta.updatedDate, '2018-12-12');
    expect(meta.site, Site.ao3);
    expect(meta.status, 'Completed');
    expect(meta.description, contains('It\u2019s always been the three of us'));
  });

  test('splits work-page tags by kind, dropping rating, warning, category', () {
    final meta = parseAo3(_fixture('ao3_16957743.html'), url);

    expect(meta.fandoms, ['Harry Potter - J. K. Rowling']);
    expect(meta.pairings, [
      'Hermione Granger/Harry Potter/Ron Weasley',
      'Harry Potter/Ginny Weasley',
      'Angelina Johnson/George Weasley',
    ]);
    expect(meta.characters, [
      'Harry Potter',
      'Ron Weasley',
      'Hermione Granger',
      'George Weasley',
      'Ginny Weasley',
    ]);
    expect(meta.tags, [
      'The Deathly Hallows',
      'Not Epilogue Compliant',
      'Plot Twists',
      'Angst',
      'Hurt/Comfort',
    ]);
  });

  test('keeps paragraph breaks in the summary', () {
    final meta = parseAo3(_fixture('ao3_16957743.html'), url);

    expect(
      meta.description,
      contains('into her shoulder.\n\n\u201cWe\u2019ve dealt'),
    );
    expect(meta.description, isNot(contains('<p>')));
  });

  test('detects restricted work', () {
    final html = _fixture('ao3_restricted.html');
    expect(
      () => parseAo3(html, 'https://archiveofourown.org/works/12345'),
      throwsA(isA<AuthRequiredException>()),
    );
  });

  test('detects missing work', () {
    final html = '<html><body><p>Something went wrong</p></body></html>';
    expect(
      () => parseAo3(html, 'https://archiveofourown.org/works/99999999'),
      throwsA(isA<StoryNotFoundException>()),
    );
  });

  test('parses adult content warning page', () {
    final html = _fixture('ao3_adult_warning.html');
    final meta = parseAo3(html, 'https://archiveofourown.org/works/10057010');

    expect(meta.title, 'All the Young Dudes');
    expect(meta.author, 'MsKingBean89');
    expect(meta.wordCount, 526969);
    expect(meta.chapterCount, 188);
    expect(meta.createdDate, '2018-11-12');
    expect(meta.site, Site.ao3);
    expect(meta.status, 'Completed');
    expect(meta.fandoms, ['Harry Potter - J. K. Rowling']);
    expect(meta.pairings, contains('Sirius Black/Remus Lupin'));
    expect(meta.characters, contains('Remus Lupin'));
    expect(meta.tags.any((t) => t.contains('Marauders')), isTrue);
    expect(meta.tags, isNot(contains('Graphic Depictions Of Violence')));
    expect(meta.description, contains('LONG fic charting the marauders'));
  });

  test('validates session token format', () {
    expect(validateSessionToken('abc123+/=valid'), isTrue);
    expect(validateSessionToken('bad token!'), isFalse);
    expect(validateSessionToken(''), isFalse);
  });

  group('AO3 authentication', () {
    test('extractAo3CsrfToken finds token from input or meta tag', () {
      const htmlInput = '''
        <form id="new_user_session" action="/users/login" method="post">
          <input name="authenticity_token" value="test-token-input-123" />
        </form>
      ''';
      expect(extractAo3CsrfToken(htmlInput), 'test-token-input-123');

      const htmlMeta = '''
        <meta name="csrf-token" content="test-token-meta-456" />
      ''';
      expect(extractAo3CsrfToken(htmlMeta), 'test-token-meta-456');

      expect(extractAo3CsrfToken('<div>No token here</div>'), isNull);
    });

    test(
      'loginAo3 succeeds and returns Ao3AuthSession with cookie and username',
      () async {
        final mockClient = MockClient((request) async {
          if (request.method == 'GET' &&
              request.url.toString() ==
                  'https://archiveofourown.org/users/login') {
            return http.Response(
              '<form id="new_user_session" action="/users/login">'
              '<input name="authenticity_token" value="csrf-abc-123" />'
              '</form>',
              200,
              headers: {
                'set-cookie': '_otwarchive_session=init_cookie; path=/',
              },
            );
          }
          if (request.method == 'POST' &&
              request.url.toString() ==
                  'https://archiveofourown.org/users/login') {
            expect(request.bodyFields['authenticity_token'], 'csrf-abc-123');
            expect(request.bodyFields['user[login]'], 'myuser');
            expect(request.bodyFields['user[password]'], 'mypassword');
            expect(request.bodyFields['user[remember_me]'], '1');
            expect(
              request.headers['cookie'],
              contains('_otwarchive_session=init_cookie'),
            );
            expect(
              request.headers['cookie'],
              contains('accepted_tos=20241119'),
            );

            return http.Response(
              '',
              302,
              headers: {
                'location': 'https://archiveofourown.org/users/myuser',
                'set-cookie':
                    '_otwarchive_session=new_session_token_xyz; path=/; HttpOnly; Secure',
              },
            );
          }
          return http.Response('Not found', 404);
        });

        final session = await loginAo3(
          mockClient,
          username: 'myuser',
          password: 'mypassword',
        );

        expect(session.sessionToken, 'new_session_token_xyz');
        expect(session.username, 'myuser');
      },
    );

    test(
      'loginAo3 throws AuthFailedException when credentials are invalid',
      () async {
        final mockClient = MockClient((request) async {
          if (request.method == 'GET') {
            return http.Response(
              '<form id="new_user_session" action="/users/login">'
              '<input name="authenticity_token" value="csrf-abc-123" />'
              '</form>',
              200,
            );
          }
          if (request.method == 'POST') {
            return http.Response(
              '<html><body>'
              '<div class="flash error">The password or user name you entered doesn\'t match our records</div>'
              '</body></html>',
              200,
            );
          }
          return http.Response('', 404);
        });

        expect(
          () => loginAo3(
            mockClient,
            username: 'myuser',
            password: 'wrongpassword',
          ),
          throwsA(
            isA<AuthFailedException>().having(
              (e) => e.message,
              'message',
              contains("doesn't match our records"),
            ),
          ),
        );
      },
    );

    test(
      'loginAo3 throws ParseException when CSRF token cannot be found',
      () async {
        final mockClient = MockClient((request) async {
          return http.Response(
            '<html><body><div>No form</div></body></html>',
            200,
          );
        });

        expect(
          () => loginAo3(mockClient, username: 'u', password: 'p'),
          throwsA(isA<ParseException>()),
        );
      },
    );

    test('loginAo3 reports status and redirect when no session cookie comes '
        'back', () async {
      final mockClient = MockClient((request) async {
        if (request.method == 'GET') {
          return http.Response(
            '<form id="new_user_session"><input name="authenticity_token" value="token"/></form>',
            200,
          );
        }
        return http.Response(
          '',
          302,
          headers: {
            'location': 'https://archiveofourown.org/tos',
            'set-cookie': 'flash_is_set=1; path=/',
          },
        );
      });

      expect(
        () => loginAo3(mockClient, username: 'u', password: 'p'),
        throwsA(
          isA<AuthFailedException>().having(
            (e) => e.message,
            'message',
            allOf(contains('302'), contains('https://archiveofourown.org/tos')),
          ),
        ),
      );
    });

    test('loginAo3 throws FetchException on HTTP 429', () async {
      final mockClient = MockClient((request) async {
        if (request.method == 'GET') {
          return http.Response(
            '<form id="new_user_session"><input name="authenticity_token" value="token"/></form>',
            200,
          );
        }
        return http.Response('Too many requests', 429);
      });

      expect(
        () => loginAo3(mockClient, username: 'u', password: 'p'),
        throwsA(isA<FetchException>()),
      );
    });

    test(
      'loginAo3 delegates to FicfetchProxyClient when client is proxy',
      () async {
        final mockInner = MockClient((request) async {
          if (request.method == 'POST' && request.url.path == '/ao3/login') {
            return http.Response(
              '{"sessionToken": "proxy-token-789", "username": "proxyuser"}',
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response('', 404);
        });

        final proxy = FicfetchProxyClient(
          inner: mockInner,
          proxyBase: 'https://api.ficshelf.app',
        );

        final session = await loginAo3(
          proxy,
          username: 'proxyuser',
          password: 'proxypassword',
        );

        expect(session.sessionToken, 'proxy-token-789');
        expect(session.username, 'proxyuser');
      },
    );
  });

  group('parseAo3Content', () {
    test('splits a multi-chapter full-work page into chapters', () {
      final content = parseAo3Content(
        _fixture('ao3_multichapter_90934086.html'),
        'https://archiveofourown.org/works/90934086',
      );

      expect(content.chapters.map((c) => c.index), [1, 2]);
      expect(content.chapters.map((c) => c.title), ['Chapter 1', 'Chapter 2']);
      expect(content.chapters.first.html, startsWith('<p>Hans Capon stares'));
      expect(content.chapters.last.html, startsWith('<p>"Mutt."</p>'));
      expect(content.chapters.first.html, isNot(contains('Chapter Text')));
    });

    test('treats a single-chapter work as one chapter', () {
      final content = parseAo3Content(_fixture('ao3_16957743.html'), url);

      expect(content.chapters, hasLength(1));
      expect(content.chapters.single.title, 'for as long as you need us');
      expect(content.chapters.single.html, isNotEmpty);
    });

    test('still reports restricted works as AuthRequiredException', () {
      expect(
        () => parseAo3Content(_fixture('ao3_restricted.html'), url),
        throwsA(isA<AuthRequiredException>()),
      );
    });
  });

  test('fetchAo3Content requests the full work', () async {
    late Uri requested;
    final client = MockClient((request) async {
      requested = request.url;
      return http.Response.bytes(
        utf8.encode(_fixture('ao3_multichapter_90934086.html')),
        200,
      );
    });

    final content = await fetchAo3Content(
      client,
      'https://archiveofourown.org/works/90934086',
    );

    expect(requested.queryParameters['view_full_work'], 'true');
    expect(content.chapters, hasLength(2));
  });
}
