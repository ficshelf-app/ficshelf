import 'dart:io';

import 'package:http/http.dart';
import 'package:test/test.dart';

import 'package:ficfetch/src/exceptions.dart';
import 'package:ficfetch/src/models.dart';
import 'package:ficfetch/src/scrapers/common.dart';
import 'package:ficfetch/src/scrapers/ffn.dart';

String _fixture(String name) =>
    File('test/fixtures/$name').readAsStringSync();

void main() {
  test('parses FFN fixture', () {
    final html = _fixture('ffn_5782108.html');
    final meta = parseFfn(html, 'https://www.fanfiction.net/s/5782108/1/');

    expect(meta.title, 'Harry Potter and the Methods of Rationality');
    expect(meta.author, 'Less Wrong');
    expect(meta.wordCount, 661619);
    expect(meta.chapterCount, 122);
    expect(meta.createdDate, '2010-02-28');
    expect(meta.updatedDate, '2015-03-14');
    expect(meta.site, Site.ffn);
    expect(meta.status, 'Completed');
    expect(meta.tags, contains('Drama'));
    expect(meta.tags, contains('Humor'));
  });

  // --- Anti-bot challenge handling -------------------------------------
  //
  // Cloudflare serves the same interstitial with HTTP 403 and HTTP 200.
  // Both must be reported as a fetch failure, never as a missing story:
  // a caller that trusts "not found" will cache away a live story.

  group('Cloudflare challenge is not a missing story', () {
    test('challenge body served with HTTP 200 throws FetchError', () {
      final html = _fixture('ffn_cloudflare_200.html');

      expect(
        () => parseFfn(html, 'https://www.fanfiction.net/s/13361948/1/'),
        throwsA(
          isA<FetchError>().having(
            (e) => e.message,
            'message',
            contains('anti-bot challenge'),
          ),
        ),
      );
    });

    test('challenge body served with HTTP 403 throws FetchError', () {
      final html = _fixture('ffn_cloudflare_403.html');

      expect(
        () => parseFfn(html, 'https://www.fanfiction.net/s/13361948/1/'),
        throwsA(isA<FetchError>()),
      );
    });

    test('challenge is never reported as StoryNotFoundError', () {
      final html = _fixture('ffn_cloudflare_200.html');

      expect(
        () => parseFfn(html, 'https://www.fanfiction.net/s/13361948/1/'),
        throwsA(isNot(isA<StoryNotFoundError>())),
      );
    });

    test('looksLikeChallenge matches challenge bodies', () {
      expect(looksLikeChallenge(_fixture('ffn_cloudflare_200.html')), isTrue);
      expect(looksLikeChallenge(_fixture('ffn_5782108.html')), isFalse);
      expect(looksLikeChallenge(_fixture('ffn_missing_story.html')), isFalse);
    });

    test('normal Cloudflare-served pages are not challenges', () {
      // Regression guard: Cloudflare injects `challenge-platform` into every
      // page it serves, so a marker list containing it would report ordinary
      // story pages as blocked. Every successful fixture must stay clean.
      for (final fixture in const [
        'ffn_5782108.html',
        'ffn_missing_story.html',
        'ao3_16957743.html',
        'ao3_adult_warning.html',
        'siye_130812.html',
        'siye_author_130812.html',
      ]) {
        expect(
          looksLikeChallenge(_fixture(fixture)),
          isFalse,
          reason: '$fixture must not be detected as a challenge',
        );
      }
    });
  });

  // --- Genuinely missing stories ---------------------------------------

  group('missing stories', () {
    test('FFN shell page with no story throws StoryNotFoundError', () {
      final html = _fixture('ffn_missing_story.html');

      expect(
        () => parseFfn(html, 'https://www.fanfiction.net/s/1/1/'),
        throwsA(isA<StoryNotFoundError>()),
      );
    });

    test('unrecognisable page throws ParseError, not StoryNotFoundError', () {
      expect(
        () => parseFfn(
          '<html><body><p>Something else entirely.</p></body></html>',
          'https://www.fanfiction.net/s/1/1/',
        ),
        throwsA(
          isA<ParseError>().having(
            (e) => e.message,
            'message',
            contains('did not contain story metadata'),
          ),
        ),
      );
    });
  });

  // --- Block classification --------------------------------------------

  group('isCloudflareBlock', () {
    Response withBody(String body, int status) =>
        Response(body, status, headers: {'content-type': 'text/html'});

    test('detects a 403 challenge', () {
      expect(
        isCloudflareBlock(
          withBody(_fixture('ffn_cloudflare_403.html'), 403),
        ),
        isTrue,
      );
    });

    test('detects a 503 challenge', () {
      expect(
        isCloudflareBlock(
          withBody(_fixture('ffn_cloudflare_403.html'), 503),
        ),
        isTrue,
      );
    });

    test('does not flag a genuine 403 that is not a challenge', () {
      // An AO3-style permission error must stay distinguishable from a
      // block, otherwise real errors get reported as Cloudflare trouble.
      expect(
        isCloudflareBlock(withBody('<html>Forbidden</html>', 403)),
        isFalse,
      );
    });
  });
}
