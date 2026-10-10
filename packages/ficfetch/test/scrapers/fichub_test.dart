import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import 'package:ficfetch/src/exceptions.dart';
import 'package:ficfetch/src/models.dart';
import 'package:ficfetch/src/scrapers/fichub.dart';

Map<String, dynamic> _fixture(String name) =>
    jsonDecode(File('test/fixtures/$name').readAsStringSync())
        as Map<String, dynamic>;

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
      expect(meta.tags, [
        'Drama',
        'Humor',
        'Harry P.',
        'Hermione G.',
      ]);
    });

    test('de-slashes Hurt/Comfort before splitting genres', () {
      // '/' is the genre separator, so an unsplit pair would come back as two
      // bogus genres. parseFfn guards against this the same way.
      final base = _fixture('fichub_ffn.json');
      final payload =
          jsonDecode(
                jsonEncode({
                  ...base,
                  'rawExtendedMeta': {
                    ...base['rawExtendedMeta'] as Map,
                    'genres': 'Drama/Hurt/Comfort',
                  },
                }),
              )
              as Map<String, dynamic>;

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
}
