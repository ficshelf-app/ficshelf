import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

import 'package:ficfetch/src/exceptions.dart';
import 'package:ficfetch/src/models.dart';
import 'package:ficfetch/src/scrapers/fichub.dart';

import '../test_helper.dart';

Map<String, dynamic> _fixture(String name) =>
    jsonDecode(fixture(name)) as Map<String, dynamic>;

void main() {
  group('parseFichub — AO3', () {
    late FicMetadata meta;

    setUp(() {
      meta = parseFichub(
        _fixture('fichub_ao3.json'),
        canonicalUrl: 'https://archiveofourown.org/works/16957743',
        site: Site.ao3,
      );
    });

    test('maps the scalar fields', () {
      expect(meta.title, 'for as long as you need us');
      expect(meta.author, 'ballerinaroy');
      expect(meta.wordCount, 5873);
      expect(meta.chapterCount, 1);
      expect(meta.site, Site.ao3);
      expect(meta.status, 'Ongoing');
    });

    test('narrows timestamps to the yyyy-MM-dd the scrapers emit', () {
      // FicHub sends 2018-12-12T00:00:00; ficfetch's contract is a bare date.
      expect(meta.createdDate, '2018-12-12');
      expect(meta.updatedDate, '2018-12-12');
    });

    test('uses the caller-supplied canonical URL, not FicHub\'s echo', () {
      // FicHub's own `source` comes back as
      // https://archiveofourown.org/works/16957743?view_adult=true
      expect(
        _fixture('fichub_ao3.json')['source'],
        contains('view_adult=true'),
      );
      expect(meta.source, 'https://archiveofourown.org/works/16957743');
    });

    test('collects tags in work-page order', () {
      expect(meta.tags, [
        'F/M',
        'Multi',
        'Harry Potter - J. K. Rowling',
        'Hermione Granger/Harry Potter/Ron Weasley',
        'Harry Potter/Ginny Weasley',
        'Angelina Johnson/George Weasley',
        'Harry Potter',
        'Ron Weasley',
        'Hermione Granger',
        'George Weasley',
        'Ginny Weasley',
        'The Deathly Hallows',
        'Not Epilogue Compliant',
        'Plot Twists',
        'Angst',
        'Hurt/Comfort',
        'Teen And Up Audiences',
      ]);
    });

    test('strips HTML and decodes entities out of the description', () {
      expect(meta.description, startsWith('“It’s always been the three of us'));
      expect(meta.description, isNot(contains('&ldquo;')));
      expect(meta.description, isNot(contains('<p>')));
    });

    test('keeps paragraph breaks in the description', () {
      expect(meta.description, contains('into her shoulder.\n\n“We’ve dealt'));
    });
  });

  group('parseFichub — FanFiction.net', () {
    late FicMetadata meta;

    setUp(() {
      meta = parseFichub(
        _fixture('fichub_ffn.json'),
        canonicalUrl: 'https://www.fanfiction.net/s/5782108/1',
        site: Site.ffn,
      );
    });

    test('maps the scalar fields', () {
      expect(meta.title, 'Harry Potter and the Methods of Rationality');
      expect(meta.author, 'Less Wrong');
      expect(meta.wordCount, 661619);
      expect(meta.chapterCount, 122);
      expect(meta.site, Site.ffn);
      expect(meta.status, 'Completed');
      expect(meta.createdDate, '2010-02-28');
      expect(meta.updatedDate, '2015-03-14');
    });

    test('builds tags as genres then characters, omitting fandom', () {
      // Matches parseFfn, which does not put fandom in tags either.
      expect(meta.tags, ['Drama', 'Humor', 'Harry P.', 'Hermione G.']);
    });

    test('de-slashes Hurt/Comfort before splitting genres', () {
      // '/' is the genre separator, so an unsplit pair would come back as two
      // bogus genres. parseFfn guards against this the same way.
      final base = _fixture('fichub_ffn.json');
      final payload = jsonDecode(
        jsonEncode({
          ...base,
          'rawExtendedMeta': {
            ...base['rawExtendedMeta'] as Map,
            'genres': 'Drama/Hurt/Comfort',
          },
        }),
      ) as Map<String, dynamic>;

      final meta = parseFichub(
        payload,
        canonicalUrl: 'https://www.fanfiction.net/s/5782108/1',
        site: Site.ffn,
      );

      expect(meta.tags, ['Drama', 'Hurt-Comfort', 'Harry P.', 'Hermione G.']);
    });
  });

  group('error mapping', () {
    test('ret 2 is a FetchError, never a StoryNotFoundError', () {
      // The load-bearing case. `ret: 2` reads like a definitive not-found, but
      // a live SIYE story (sid 130812, HTTP 200) came back with exactly this
      // response — FicHub does not fetch SIYE on demand. Reporting
      // StoryNotFoundError would tell callers to cache away a live fic.
      final payload = _fixture('fichub_not_found.json');
      expect(payload['ret'], 2);

      expect(
        () => parseFichub(
          payload,
          canonicalUrl: 'https://www.siye.co.uk/viewstory.php?sid=130812',
          site: Site.siye,
        ),
        throwsA(
          isA<FetchError>().having(
            (e) => e,
            'is not a StoryNotFoundError',
            isNot(isA<StoryNotFoundError>()),
          ),
        ),
      );
    });

    test('err -7 is a declined FetchError, other errs are not', () {
      FetchError thrownFor(int err) {
        try {
          parseFichub(
            {
              'err': err,
              'ret': 5,
              'msg':
                  'exports are unavailable for this fic, possibly due to author request',
            },
            canonicalUrl: 'https://archiveofourown.org/works/1',
            site: Site.ao3,
          );
        } on FetchError catch (e) {
          return e;
        }
        fail('expected a FetchError');
      }

      expect(thrownFor(-7).declined, isTrue);
      expect(thrownFor(-7).site, 'FicHub');
      expect(thrownFor(-1).declined, isFalse);
    });

    test('ret 1 is a FetchError too', () {
      // FicHub could not parse the URL at all. Says nothing about the fic.
      final payload = _fixture('fichub_unsupported_source.json');
      expect(payload['ret'], 1);

      expect(
        () => parseFichub(
          payload,
          canonicalUrl: 'https://example.com/story/1',
          site: Site.ao3,
        ),
        throwsA(
          isA<FetchError>().having(
            (e) => e,
            'is not a StoryNotFoundError',
            isNot(isA<StoryNotFoundError>()),
          ),
        ),
      );
    });

    test('a 200 response with no title is a FetchError', () {
      expect(
        () => parseFichub(
          {'author': 'nobody'},
          canonicalUrl: 'https://archiveofourown.org/works/16957743',
          site: Site.ao3,
        ),
        throwsA(isA<FetchError>()),
      );
    });
  });

  group('fichubKnownSites', () {
    test('is not a gate — every site ficfetch parses is offered to FicHub', () {
      // Regression guard for a mistake: an early version excluded SIYE based
      // on one probe, which wrongly read `ret: 1` as "no adapter".
      expect(fichubKnownSites, contains(Site.siye));
      expect(fichubKnownSites, containsAll(Site.values));
    });
  });

  group('parseFichubEpub', () {
    test('extracts epubUrl and builds fileName from metadata', () {
      final parsed = parseFichubEpub(
        _fixture('fichub_epub.json'),
        canonicalUrl: 'https://archiveofourown.org/works/16957743',
        site: Site.ao3,
      );

      expect(
        parsed.epubUrl,
        '/cache/epub/3NaKp3U6/for_as_long_as_you_need_us_by_ballerinaroy-3NaKp3U6.epub?h=4e2e120c13f6a26f80da407deae773ad',
      );
      expect(parsed.fileName, 'for as long as you need us - ballerinaroy.epub');
      expect(parsed.metadata?.title, 'for as long as you need us');
      expect(parsed.metadata?.author, 'ballerinaroy');
    });

    test('sanitizes illegal filesystem characters in title and author', () {
      final parsed = parseFichubEpub(
        {
          'epub_url': '/download.epub',
          'meta': {
            'title': 'Illegal/Title:Special*Chars?',
            'author': 'Author|Name<X>',
            'status': 'complete',
          },
        },
        canonicalUrl: 'https://archiveofourown.org/works/1',
        site: Site.ao3,
      );

      expect(
        parsed.fileName,
        'Illegal_Title_Special_Chars_ - Author_Name_X_.epub',
      );
    });

    test('falls back to slug when meta is missing', () {
      final parsed = parseFichubEpub(
        {'epub_url': '/download.epub', 'slug': 'story_slug'},
        canonicalUrl: 'https://archiveofourown.org/works/1',
        site: Site.ao3,
      );

      expect(parsed.fileName, 'story_slug.epub');
    });

    test('throws FetchError when err is non-zero', () {
      expect(
        () => parseFichubEpub(
          {'err': -1, 'ret': 2, 'msg': 'unable to find fic'},
          canonicalUrl: 'https://archiveofourown.org/works/1',
          site: Site.ao3,
        ),
        throwsA(
          isA<FetchError>().having(
            (e) => e.message,
            'message',
            contains('unable to find fic'),
          ),
        ),
      );
    });

    test('throws FetchError when epub_url is missing', () {
      expect(
        () => parseFichubEpub(
          {'err': 0},
          canonicalUrl: 'https://archiveofourown.org/works/1',
          site: Site.ao3,
        ),
        throwsA(isA<FetchError>()),
      );
    });
  });

  group('fetchFichubEpub', () {
    test('fetches metadata and downloads epub bytes successfully', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v0/epub') {
          return http.Response(
            jsonEncode({
              'err': 0,
              'epub_url': '/cache/epub/123/story.epub',
              'meta': {
                'title': 'Test Story',
                'author': 'Test Author',
                'status': 'complete',
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path == '/cache/epub/123/story.epub') {
          return http.Response.bytes(
            Uint8List.fromList([1, 2, 3, 4]),
            200,
            headers: {'content-type': 'application/epub+zip'},
          );
        }
        return http.Response('Not found', 404);
      });

      final epub = await fetchFichubEpub(
        mockClient,
        'https://archiveofourown.org/works/123',
        canonicalUrl: 'https://archiveofourown.org/works/123',
        site: Site.ao3,
      );

      expect(epub.bytes, Uint8List.fromList([1, 2, 3, 4]));
      expect(epub.fileName, 'Test Story - Test Author.epub');
      expect(epub.metadata?.title, 'Test Story');
    });

    test('throws FetchError on rate limit 429', () async {
      final mockClient = MockClient((request) async {
        return http.Response('Too Many Requests', 429);
      });

      expect(
        () => fetchFichubEpub(
          mockClient,
          'https://archiveofourown.org/works/123',
          canonicalUrl: 'https://archiveofourown.org/works/123',
          site: Site.ao3,
        ),
        throwsA(
          isA<FetchError>().having(
            (e) => e.message,
            'message',
            contains('rate limited'),
          ),
        ),
      );
    });

    test('throws FetchError when binary download fails', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v0/epub') {
          return http.Response(
            jsonEncode({'err': 0, 'epub_url': '/cache/epub/123/missing.epub'}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('Server Error', 500);
      });

      expect(
        () => fetchFichubEpub(
          mockClient,
          'https://archiveofourown.org/works/123',
          canonicalUrl: 'https://archiveofourown.org/works/123',
          site: Site.ao3,
        ),
        throwsA(isA<FetchError>()),
      );
    });
  });

  group('request serialisation', () {
    const url = 'https://archiveofourown.org/works/16957743';

    Future<FicMetadata> meta(http.Client client) =>
        fetchFichub(client, url, canonicalUrl: url, site: Site.ao3);

    test('never has two FicHub requests in flight at once', () async {
      var inFlight = 0;
      var maxInFlight = 0;
      final client = MockClient((request) async {
        maxInFlight = max(maxInFlight, ++inFlight);
        await Future<void>.delayed(const Duration(milliseconds: 5));
        inFlight--;
        return switch (request.url.path) {
          '/api/v0/meta' => http.Response(fixture('fichub_ao3.json'), 200),
          '/api/v0/epub' => http.Response(fixture('fichub_epub.json'), 200),
          _ => http.Response.bytes([1, 2, 3], 200),
        };
      });

      await Future.wait([
        for (var i = 0; i < 4; i++) meta(client),
        for (var i = 0; i < 2; i++)
          fetchFichubEpub(client, url, canonicalUrl: url, site: Site.ao3),
      ]);

      expect(maxInFlight, 1);
    });

    test('a thrown request releases the queue for the next one', () async {
      var calls = 0;
      final client = MockClient((_) async {
        if (calls++ == 0) throw http.ClientException('boom');
        return http.Response(fixture('fichub_ao3.json'), 200);
      });

      final failing = meta(client);
      final next = meta(client);

      await expectLater(failing, throwsA(isA<http.ClientException>()));
      expect((await next).title, 'for as long as you need us');
    });
  });
}
