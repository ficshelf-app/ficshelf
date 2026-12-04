import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:test/test.dart';

import 'package:ficfetch/src/exceptions.dart';
import 'package:ficfetch/src/models.dart';
import 'package:ficfetch/src/scrapers/common.dart';

/// Builds a fetch closure that replays a scripted sequence of responses,
/// repeating the last one once exhausted, and counts the attempts.
({Future<Response> Function() fetch, int Function() calls}) _scripted(
  List<Response> responses,
) {
  var calls = 0;
  Future<Response> fetch() async {
    final response =
        responses[calls < responses.length ? calls : responses.length - 1];
    calls++;
    return response;
  }

  return (fetch: fetch, calls: () => calls);
}

Response _resp(int status, {Map<String, String>? headers, String body = ''}) =>
    Response(body, status, headers: headers ?? {});

void main() {
  group('retry policy', () {
    test('429 is retryable', () {
      expect(isRateLimited(_resp(429)), isTrue);
    });

    test('a Cloudflare challenge is NOT retryable', () {
      // Replaying an identical request does not clear a JS challenge, so
      // retrying only burns time and hammers the origin.
      final challenge = _resp(403, body: 'Just a moment...');
      expect(
        looksLikeChallenge(challenge.body),
        isTrue,
        reason: 'should still be classified as a block',
      );
      expect(
        isRateLimited(challenge),
        isFalse,
        reason: 'but must not be retried',
      );
    });

    test('retries a 429 and succeeds', () async {
      final script = _scripted([
        _resp(429, headers: {'retry-after': '0'}),
        _resp(429, headers: {'retry-after': '0'}),
        _resp(200, body: 'ok'),
      ]);

      final response = await retryWithBackoff(
        script.fetch,
        baseDelay: Duration.zero,
        maxDelay: Duration.zero,
      );

      expect(response.statusCode, 200);
      expect(script.calls(), 3);
    });

    test('does not retry a challenge — fails after one request', () async {
      final script = _scripted([_resp(403, body: 'Just a moment...')]);

      final sw = Stopwatch()..start();
      final response = await retryWithBackoff(
        script.fetch,
        baseDelay: const Duration(seconds: 5),
      );
      sw.stop();

      expect(response.statusCode, 403);
      expect(script.calls(), 1, reason: 'challenge must not be retried');
      expect(
        sw.elapsedMilliseconds,
        lessThan(1000),
        reason: 'must fail fast instead of backing off',
      );
    });

    test('caps a hostile Retry-After header at maxDelay', () async {
      final script = _scripted([
        _resp(429, headers: {'retry-after': '3600'}),
        _resp(200, body: 'ok'),
      ]);

      final sw = Stopwatch()..start();
      await retryWithBackoff(
        script.fetch,
        maxDelay: const Duration(milliseconds: 50),
      );
      sw.stop();

      expect(script.calls(), 2);
      expect(sw.elapsedMilliseconds, lessThan(2000));
    });
  });

  group('timeout', () {
    test(
      'a hanging request throws FetchException instead of blocking',
      () async {
        await expectLater(
          retryWithBackoff(
            () => Future.delayed(
              const Duration(seconds: 30),
              () => _resp(200, body: 'too late'),
            ),
            timeout: const Duration(milliseconds: 50),
          ),
          throwsA(
            isA<FetchException>().having(
              (e) => e.message,
              'message',
              contains('timed out'),
            ),
          ),
        );
      },
    );
  });

  group('challenge classification is independent of retry', () {
    test('a 200 challenge is classified but not retried', () {
      final challenge = _resp(200, body: 'Just a moment...');
      expect(looksLikeChallenge(challenge.body), isTrue);
      expect(isRateLimited(challenge), isFalse);
    });

    test('a genuine 403 stays a genuine 403', () {
      final forbidden = _resp(403, body: '<html>Forbidden</html>');
      expect(looksLikeChallenge(forbidden.body), isFalse);
      expect(isRateLimited(forbidden), isFalse);
    });
  });

  group('htmlToText', () {
    String? text(String html) => htmlToText(html_parser.parseFragment(html));

    test('turns <br> into newlines and drops styling', () {
      expect(
        text('Line one.<br><br><i>Line</i> <b>two</b>.<br />Line three.'),
        'Line one.\n\nLine two.\nLine three.',
      );
    });

    test(
      'separates paragraphs with a blank line and ignores source layout',
      () {
        expect(
          text('\n   <p>First\n   half.</p>\n   <p>Second.</p>\n'),
          'First half.\n\nSecond.',
        );
      },
    );

    test('is null for a missing node', () {
      expect(htmlToText(null), isNull);
    });
  });

  group('getOrThrow', () {
    Future<Response> get(int status, {String body = '', Site? site}) =>
        getOrThrow(
          MockClient((_) async => Response(body, status)),
          Uri.parse('https://example.org'),
          site: site,
        );

    test('reports the status code and which site refused', () {
      expect(
        get(418, site: Site.ao3),
        throwsA(
          isA<FetchException>()
              .having((e) => e.statusCode, 'statusCode', 418)
              .having((e) => e.site, 'site', Site.ao3)
              .having((e) => e.fichub, 'fichub', isFalse)
              .having((e) => e.message, 'message', 'AO3 returned status 418'),
        ),
      );
    });

    test('blames FicHub without a site', () {
      expect(
        get(500),
        throwsA(
          isA<FetchException>()
              .having((e) => e.site, 'site', isNull)
              .having((e) => e.fichub, 'fichub', isTrue),
        ),
      );
    });

    test('names an anti-bot challenge', () {
      expect(
        get(403, body: 'Just a moment...', site: Site.ffn),
        throwsA(
          isA<FetchException>().having(
            (e) => e.message,
            'message',
            startsWith(
              'FanFiction.net blocked the request with an anti-bot challenge',
            ),
          ),
        ),
      );
    });
  });
}
