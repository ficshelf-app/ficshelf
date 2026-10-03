import 'dart:io';

import 'package:http/http.dart';
import 'package:test/test.dart';

import 'package:ficfetch/src/ficfetch_client.dart';
import 'package:ficfetch/src/exceptions.dart';
import 'package:ficfetch/src/models.dart';

String _fixture(String name) => File('test/fixtures/$name').readAsStringSync();

/// A stub HTTP client that returns fixture HTML based on the request URL.
class _StubClient extends BaseClient {
  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    final url = request.url.toString();
    String body;
    int statusCode = 200;

    if (url.contains('archiveofourown.org')) {
      body = _fixture('ao3_16957743.html');
    } else if (url.contains('fanfiction.net')) {
      body = _fixture('ffn_5782108.html');
    } else if (url.contains('viewuser.php')) {
      body = _fixture('siye_author_130812.html');
    } else if (url.contains('siye.co.uk')) {
      body = _fixture('siye_130812.html');
    } else {
      statusCode = 404;
      body = 'Not Found';
    }

    return StreamedResponse(
      Stream.value(body.codeUnits),
      statusCode,
      contentLength: body.length,
      request: request,
    );
  }
}

void main() {
  late FicfetchClient client;

  setUp(() {
    client = FicfetchClient(_StubClient());
  });

  test('fetches AO3 metadata', () async {
    final meta = await client.fetchMetadata(
      'https://archiveofourown.org/works/16957743',
    );
    expect(meta.title, 'for as long as you need us');
    expect(meta.site, Site.ao3);
  });

  test('fetches FFN metadata', () async {
    final meta = await client.fetchMetadata(
      'https://www.fanfiction.net/s/5782108/1/',
    );
    expect(meta.title, 'Harry Potter and the Methods of Rationality');
    expect(meta.site, Site.ffn);
  });

  test('fetches SIYE metadata', () async {
    final meta = await client.fetchMetadata(
      'https://siye.co.uk/viewstory.php?sid=130812',
    );
    expect(meta.title, 'What the Room Required');
    expect(meta.site, Site.siye);
  });

  test('rejects unsupported URL', () async {
    expect(
      () => client.fetchMetadata('https://example.com/story/123'),
      throwsA(isA<UnsupportedUrlError>()),
    );
  });

  test('ignores AO3 session token on non-AO3 URL', () async {
    // Session tokens are silently ignored for non-AO3 sites.
    final meta = await client.fetchMetadata(
      'https://www.fanfiction.net/s/5782108/1/',
      ao3SessionToken: 'abc123',
    );
    expect(meta.site, Site.ffn);
  });

  test('rejects invalid AO3 session token format', () async {
    expect(
      () => client.fetchMetadata(
        'https://archiveofourown.org/works/12345',
        ao3SessionToken: 'bad token!',
      ),
      throwsA(isA<UnsupportedUrlError>()),
    );
  });

  test('reports a challenge as FetchError, never StoryNotFound', () async {
    // The contract that matters to callers: a Cloudflare challenge must not
    // be reported as a missing story, or callers will cache away a live fic.
    // The CLI maps this to exit code 1 (fetch_error), not 3 (not_found).
    final challenged = FicfetchClient(_ChallengeClient());

    await expectLater(
      challenged.fetchMetadata('https://www.fanfiction.net/s/13361948/1/'),
      throwsA(isA<FetchError>()),
    );
    await expectLater(
      challenged.fetchMetadata('https://www.fanfiction.net/s/13361948/1/'),
      throwsA(isNot(isA<StoryNotFoundError>())),
    );
  });

  test('reports a genuinely deleted FFN story as not found', () async {
    final deleted = FicfetchClient(_DeletedStoryClient());

    await expectLater(
      deleted.fetchMetadata('https://www.fanfiction.net/s/13676003/1/'),
      throwsA(isA<StoryNotFoundError>()),
    );
  });

  group('close()', () {
    test('closes both the primary and proxy clients', () {
      final primary = _CloseTrackingClient();
      final proxy = _CloseTrackingClient();
      FicfetchClient(primary, proxyClient: proxy).close();

      expect(primary.closed, 1);
      expect(proxy.closed, 1);
    });

    test('is safe to call twice', () {
      final primary = _CloseTrackingClient();
      final owned = FicfetchClient(primary);
      owned.close();
      owned.close();
      expect(primary.closed, 2);
    });
  });

  group('racing clients', () {
    test('prefers a definitive error over a transient FetchError', () async {
      // The direct client is blocked (FetchError); the proxy knows the story
      // is gone. Reporting "blocked" would send the caller down the retry
      // path forever instead of telling them the story does not exist.
      final raced = FicfetchClient(
        _ChallengeClient(),
        proxyClient: _DeletedStoryClient(),
      );

      await expectLater(
        raced.fetchMetadata('https://www.fanfiction.net/s/13361948/1/'),
        throwsA(isA<StoryNotFoundError>()),
      );
    });

    test('a blocked direct client does not mask the proxy', () async {
      final raced = FicfetchClient(
        _ChallengeClient(),
        proxyClient: _StubClient(),
      );

      final meta = await raced.fetchMetadata(
        'https://www.fanfiction.net/s/5782108/1/',
      );
      expect(meta.title, 'Harry Potter and the Methods of Rationality');
    });
  });
}

/// Records how many times [close] was called.
class _CloseTrackingClient extends _StubClient {
  int closed = 0;

  @override
  void close() => closed++;
}

/// Serves a Cloudflare interstitial with HTTP 200 — the status code that
/// previously slipped past `isCloudflareBlock` and produced a false
/// "story not found".
class _ChallengeClient extends BaseClient {
  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    final body = File(
      'test/fixtures/ffn_cloudflare_200.html',
    ).readAsStringSync();
    return StreamedResponse(
      Stream.value(body.codeUnits),
      200,
      contentLength: body.length,
      request: request,
    );
  }
}

/// Serves the FFN page shell FFN returns for an unknown story id.
class _DeletedStoryClient extends BaseClient {
  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    final body = File(
      'test/fixtures/ffn_missing_story.html',
    ).readAsStringSync();
    return StreamedResponse(
      Stream.value(body.codeUnits),
      200,
      contentLength: body.length,
      request: request,
    );
  }
}
