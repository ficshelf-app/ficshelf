import 'package:http/http.dart';
import 'package:test/test.dart';

import 'package:ficfetch/src/exceptions.dart';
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

Response _resp(
  int status, {
  Map<String, String>? headers,
  String body = '',
}) => Response(body, status, headers: headers ?? {});

void main() {
  group('retry policy', () {
    test('429 is retryable', () {
      expect(isRetryableResponse(_resp(429)), isTrue);
      expect(isRateLimited(_resp(429)), isTrue);
    });

    test('a Cloudflare challenge is NOT retryable', () {
      // Replaying an identical request does not clear a JS challenge, so
      // retrying only burns time and hammers the origin.
      final challenge = _resp(403, body: 'Just a moment...');
      expect(
        isCloudflareBlock(challenge),
        isTrue,
        reason: 'should still be classified as a block',
      );
      expect(
        isRetryableResponse(challenge),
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

    test('shouldRetry overrides the default policy', () async {
      final script = _scripted([_resp(403, body: 'Just a moment...')]);

      await retryWithBackoff(
        script.fetch,
        shouldRetry: (_) => true,
        maxRetries: 2,
        baseDelay: Duration.zero,
        maxDelay: Duration.zero,
      );

      expect(script.calls(), 3, reason: 'caller opted into retrying');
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
    test('a hanging request throws FetchError instead of blocking', () async {
      await expectLater(
        retryWithBackoff(
          () => Future.delayed(
            const Duration(seconds: 30),
            () => _resp(200, body: 'too late'),
          ),
          timeout: const Duration(milliseconds: 50),
        ),
        throwsA(
          isA<FetchError>().having(
            (e) => e.message,
            'message',
            contains('timed out'),
          ),
        ),
      );
    });
  });

  group('challenge classification is independent of retry', () {
    test('a 200 challenge is classified but not retried', () {
      final challenge = _resp(200, body: 'Just a moment...');
      expect(looksLikeChallenge(challenge.body), isTrue);
      expect(isRetryableResponse(challenge), isFalse);
    });

    test('a genuine 403 stays a genuine 403', () {
      final forbidden = _resp(403, body: '<html>Forbidden</html>');
      expect(looksLikeChallenge(forbidden.body), isFalse);
      expect(isCloudflareBlock(forbidden), isFalse);
      expect(isRetryableResponse(forbidden), isFalse);
    });
  });
}
