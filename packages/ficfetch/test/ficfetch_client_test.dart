import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:http/http.dart';
import 'package:test/test.dart';

import 'package:ficfetch/src/ficfetch_client.dart';
import 'package:ficfetch/src/exceptions.dart';
import 'package:ficfetch/src/models.dart';
import 'package:ficfetch/src/scrapers/fichub.dart';
import 'test_helper.dart';

String _fixture(String name) => fixture(name);

/// A stub HTTP client that returns fixture HTML based on the request URL.
class _StubClient extends BaseClient {
  /// Forces which captured FicHub payload is served, instead of matching on
  /// the queried URL. Used to make the FicHub leg disagree with the direct one.
  final String? forceFichubFixture;

  /// Overrides the FanFiction.net page served, instead of the full fixture.
  final String? ffnHtml;

  _StubClient({this.forceFichubFixture, this.ffnHtml});

  /// Every URL this client was asked for, in order.
  final requests = <Uri>[];

  /// [requests] without the FicHub calls, which now accompany every fetch.
  List<Uri> get siteRequests =>
      requests.where((u) => u.host != 'fichub.net').toList();

  /// Every `fichub.net` query this client was asked, in order.
  final fichubRequests = <Uri>[];

  /// The `User-Agent` on each `fichub.net` request, in order.
  final fichubUserAgents = <String?>[];

  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    requests.add(request.url);
    final url = request.url.toString();
    String body;
    int statusCode = 200;

    // Host is checked first, and that ordering is load-bearing. The FicHub
    // URL carries the fic's own URL in its `q` parameter, and percent-encoding
    // leaves the host name itself intact — so matching on the whole URL first
    // would answer the FicHub call with the site's HTML fixture.
    if (request.url.host == 'fichub.net') {
      if (request.url.path.contains('.epub') ||
          request.url.path.contains('/cache/')) {
        final bytes = [1, 2, 3, 4];
        return StreamedResponse(
          Stream.value(bytes),
          200,
          headers: {'content-type': 'application/epub+zip'},
          contentLength: bytes.length,
          request: request,
        );
      }
      final q = request.url.queryParameters['q'] ?? '';
      fichubRequests.add(Uri.parse(q));
      fichubUserAgents.add(request.headers['user-agent']);
      if (request.url.path == '/api/v0/epub') {
        return _jsonResponse(request, _fixture('fichub_epub.json'));
      }
      final name = forceFichubFixture ?? _fichubFixtureName(q);
      return _jsonResponse(request, _fixture(name));
    }

    if (url.contains('archiveofourown.org')) {
      body = _fixture('ao3_16957743.html');
    } else if (url.contains('fanfiction.net')) {
      body = ffnHtml ?? _fixture('ffn_5782108.html');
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

/// Cloudflare blocks the fanfiction site, but FicHub — a different host — is
/// answered normally. This is what a genuinely blocked-but-recoverable fetch
/// looks like once FicHub is in the race, and it is the only way to prove the
/// contestant rescues the caller rather than merely running alongside it.
class _BlockedDirectClient extends _StubClient {
  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    final url = request.url.toString();
    if (url.contains('fichub.net')) return super.send(request);

    final body = _fixture('ffn_cloudflare_200.html');
    return StreamedResponse(
      Stream.value(body.codeUnits),
      200,
      contentLength: body.length,
      request: request,
    );
  }
}

/// Every fanfiction site answers 503 while FicHub is served normally, so the
/// first-party leg of a download loses and FicHub is the only way to win.
class _FichubOnlyClient extends _StubClient {
  @override
  Future<StreamedResponse> send(BaseRequest request) {
    if (request.url.host == 'fichub.net') return super.send(request);
    requests.add(request.url);
    return Future.value(StreamedResponse(const Stream.empty(), 503));
  }
}

/// The reverse: FicHub is down, so only the first-party scrape can win.
class _FirstPartyOnlyClient extends _StubClient {
  @override
  Future<StreamedResponse> send(BaseRequest request) {
    if (request.url.host != 'fichub.net') return super.send(request);
    return Future.value(StreamedResponse(const Stream.empty(), 500));
  }
}

/// Picks the captured FicHub payload that matches the fic being looked up.
///
/// These are verbatim responses from the live API, so the error shapes
/// (`ret: 1` vs `ret: 2`) under test are the ones FicHub really sends.
String _fichubFixtureName(String query) {
  if (query.contains('archiveofourown.org/works/16957743')) {
    return 'fichub_ao3.json';
  }
  if (query.contains('fanfiction.net/s/5782108')) {
    return 'fichub_ffn.json';
  }
  return 'fichub_not_found.json';
}

/// Serves JSON as UTF-8.
///
/// `codeUnits` would encode the fixtures as UTF-16 and mangle the non-ASCII
/// characters in the AO3 blurb, which is exactly the text these tests assert
/// on.
StreamedResponse _jsonResponse(BaseRequest request, String body) {
  final bytes = utf8.encode(body);
  return StreamedResponse(
    Stream.value(bytes),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
    contentLength: bytes.length,
    request: request,
  );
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

    test('reports AO3 being down, not FicHub declining the fic', () async {
      // AO3 answers 418 while it is down; FicHub answers instantly that it
      // won't serve AO3 works. The caller can act on the first, not the second.
      await expectLater(
        FicfetchClient(
          _Ao3DownClient(),
        ).fetchMetadata('https://archiveofourown.org/works/16957743'),
        throwsA(
          isA<FetchError>()
              .having((e) => e.statusCode, 'statusCode', 418)
              .having((e) => e.site, 'site', 'AO3')
              .having((e) => e.declined, 'declined', isFalse),
        ),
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

    test('routes SIYE through the proxy instead of ignoring it', () async {
      // On web the proxy is the only transport that survives CORS. SIYE has no
      // anti-bot protection, which is a good reason not to *race* direct
      // against proxy — but not a reason to ignore the proxy entirely, which
      // made SIYE unreachable in every browser.
      final direct = _StubClient();
      final proxy = _StubClient();

      final meta = await FicfetchClient(
        direct,
        proxyClient: proxy,
      ).fetchMetadata('https://siye.co.uk/viewstory.php?sid=130812');

      expect(meta.title, 'What the Room Required');
      expect(
        direct.requests,
        isEmpty,
        reason:
            'SIYE should not fire a doomed direct request alongside the '
            'proxy — one transport is enough',
      );
      // Story page plus author page, both via the proxy.
      expect(proxy.siteRequests, hasLength(2));
      expect(proxy.siteRequests.first.host, 'siye.co.uk');
    });

    test(
      'still uses the direct client for SIYE when there is no proxy',
      () async {
        final direct = _StubClient();

        final meta = await FicfetchClient(
          direct,
        ).fetchMetadata('https://siye.co.uk/viewstory.php?sid=130812');

        expect(meta.title, 'What the Room Required');
        expect(direct.siteRequests, hasLength(2));
      },
    );
  });

  group('FicHub contestant', () {
    test('rescues a Cloudflare-blocked FFN story', () async {
      // The whole point of the contestant: Cloudflare wins the direct fetch,
      // and FicHub — a different host, with the problem already solved —
      // answers anyway.
      final blocked = _BlockedDirectClient();

      final meta = await FicfetchClient(
        blocked,
      ).fetchMetadata('https://www.fanfiction.net/s/5782108/1/');

      expect(meta.title, 'Harry Potter and the Methods of Rationality');
      expect(meta.site, Site.ffn);
      expect(
        meta.wordCount,
        661619,
        reason: 'FicHub metadata should be mapped onto the ficfetch shape',
      );
      expect(meta.tags, ['Harry Potter', 'Harry P.', 'Hermione G.']);
      expect(blocked.fichubRequests, hasLength(1));
    });

    test('is asked for AO3 too, and its answer is normalised', () async {
      final blocked = _BlockedDirectClient();

      final meta = await FicfetchClient(
        blocked,
      ).fetchMetadata('https://archiveofourown.org/works/16957743');

      expect(meta.title, 'for as long as you need us');
      expect(meta.site, Site.ao3);
      expect(meta.status, 'Ongoing');
      expect(meta.createdDate, '2018-12-12');
      expect(meta.source, 'https://archiveofourown.org/works/16957743');
    });

    test(
      'never turns FicHub\'s "unable to find" into a StoryNotFound',
      () async {
        // Direct is Cloudflare-blocked, FicHub answers `err: -1, ret: 2`. That
        // must surface as a transient failure, not a deletion: a live SIYE
        // story returns exactly that response, because FicHub does not fetch
        // SIYE on demand.
        final blocked = _BlockedDirectClient();

        await expectLater(
          FicfetchClient(
            blocked,
          ).fetchMetadata('https://www.fanfiction.net/s/13676003/1/'),
          throwsA(
            isA<FetchError>().having(
              (e) => e,
              'is not a StoryNotFoundError',
              isNot(isA<StoryNotFoundError>()),
            ),
          ),
        );
        expect(blocked.fichubRequests, hasLength(1));
      },
    );

    test(
      'still lets a first-party result win over FicHub saying "gone"',
      () async {
        // The point of ranking FicHub last: the direct parse succeeds while
        // FicHub reports the fic as unproducible. A StoryNotFoundError must not
        // escape just because the third party doubted it.
        final stub = _StubClient(forceFichubFixture: 'fichub_not_found.json');

        final meta = await FicfetchClient(
          stub,
        ).fetchMetadata('https://archiveofourown.org/works/16957743');

        expect(meta.title, 'for as long as you need us');
        expect(meta.site, Site.ao3);
      },
    );

    test('is asked about SIYE too, which an earlier version excluded', () async {
      // The exclusion was based on one probe reading `ret: 1` as "no adapter".
      // It was a live source all along — only that fic was uncached.
      final stub = _StubClient();

      final meta = await FicfetchClient(
        stub,
      ).fetchMetadata('https://siye.co.uk/viewstory.php?sid=130812');

      expect(meta.title, 'What the Room Required');
      expect(
        stub.fichubRequests,
        hasLength(1),
        reason: 'SIYE must be offered to FicHub like any other site',
      );
    });

    test('is never asked for metadata when disabled', () async {
      final stub = _StubClient();

      final meta = await FicfetchClient(stub).fetchMetadata(
        'https://www.fanfiction.net/s/5782108/1/',
        useFichub: false,
      );

      expect(meta.site, Site.ffn);
      expect(stub.fichubRequests, isEmpty);
    });

    test('cannot rescue an EPUB download when disabled', () async {
      final stub = _FichubOnlyClient();

      await expectLater(
        FicfetchClient(stub).downloadEpub(
          'https://archiveofourown.org/works/16957743',
          useFichub: false,
        ),
        throwsA(isA<FetchError>()),
      );
      expect(stub.fichubRequests, isEmpty);
    });

    test('still builds the EPUB itself when disabled', () async {
      final stub = _FirstPartyOnlyClient();

      final epub = await FicfetchClient(stub).downloadEpub(
        'https://archiveofourown.org/works/16957743',
        useFichub: false,
      );

      expect(epub.bytes, isNotEmpty);
      expect(stub.fichubRequests, isEmpty);
    });

    test('sends an identifying User-Agent, overridable per call', () async {
      // FicHub's docs ask for this; a default they cannot change is not
      // really an option.
      final stub = _StubClient();

      await FicfetchClient(
        stub,
      ).fetchMetadata('https://www.fanfiction.net/s/5782108/1/');
      await FicfetchClient(stub).fetchMetadata(
        'https://www.fanfiction.net/s/5782108/1/',
        fichubUserAgent: 'myapp/1.2 (+https://example.com)',
      );

      expect(stub.fichubUserAgents, [
        defaultFichubUserAgent,
        'myapp/1.2 (+https://example.com)',
      ]);
    });
  });

  group('debugLog', () {
    test('names every contestant and reports the winner', () async {
      final log = <String>[];

      await FicfetchClient(
        _StubClient(),
        proxyClient: _StubClient(),
        debugLog: log.add,
      ).fetchMetadata('https://www.fanfiction.net/s/5782108/1/');

      expect(log, isNotEmpty);
      expect(
        log.where((l) => l.contains('starting')),
        hasLength(3),
        reason: 'all three contestants should announce themselves',
      );
      expect(
        log.where((l) => l.contains('WON')),
        hasLength(1),
        reason: 'exactly one contestant wins',
      );
      expect(log, contains('[ficfetch] FicHub starting'));
      expect(log, contains('[ficfetch] direct starting'));
      expect(log, contains('[ficfetch] proxy starting'));
    });

    test('dumps every contestant\'s error and stack when all fail', () async {
      // The rethrown error is the least interesting one; the losers explain
      // the failure. Without this you cannot see them at all.
      final log = <String>[];

      await expectLater(
        FicfetchClient(
          _BlockedDirectClient(),
          proxyClient: _BlockedDirectClient(),
          debugLog: log.add,
        ).fetchMetadata('https://www.fanfiction.net/s/13361948/1/'),
        throwsA(isA<FetchError>()),
      );

      final text = log.join('\n');
      expect(text, contains('all 3 contestants failed'));
      expect(
        text,
        contains('ficfetch_client.dart'),
        reason: 'stack frames should be logged, not just the error type',
      );
      expect(
        log.where((l) => l.contains('failed after')),
        hasLength(3),
        reason: 'each contestant reports its own failure',
      );
    });

    test(
      'logs a losing contestant that fails after the race is decided',
      () async {
        final log = <String>[];

        final meta = await FicfetchClient(
          _BlockedDirectClient(),
          debugLog: log.add,
        ).fetchMetadata('https://www.fanfiction.net/s/5782108/1/');

        expect(meta.title, 'Harry Potter and the Methods of Rationality');
        // Either the direct leg lost-then-failed or FicHub won; both outcomes
        // must be legible in the log rather than silently swallowed.
        expect(
          log.any(
            (l) =>
                l.contains('direct') &&
                (l.contains('failed') || l.contains('already won')),
          ),
          isTrue,
        );
      },
    );

    test('is optional and silent when null', () async {
      // Must not throw or allocate when the caller does not care.
      final meta = await FicfetchClient(
        _StubClient(),
      ).fetchMetadata('https://www.fanfiction.net/s/5782108/1/');
      expect(meta.title, 'Harry Potter and the Methods of Rationality');
    });
  });

  group('fetchContent', () {
    test('fetches AO3 as one full-work request', () async {
      final stub = _StubClient();

      final content = await FicfetchClient(
        stub,
      ).fetchContent('https://archiveofourown.org/works/16957743');

      expect(content.chapters, hasLength(1));
      expect(
        stub.siteRequests.single.queryParameters['view_full_work'],
        'true',
      );
    });

    test('sends SIYE only through the proxy', () async {
      final direct = _StubClient();
      final proxy = _StubClient();

      await FicfetchClient(
        direct,
        proxyClient: proxy,
      ).fetchContent('https://siye.co.uk/viewstory.php?sid=130812');

      expect(direct.requests, isEmpty);
      expect(
        proxy.siteRequests.map((u) => u.queryParameters['action']),
        contains('printable'),
      );
    });

    test('continues FFN on the client that won the first page', () async {
      final html = ffnStoryWithChapters(5);
      final direct = _StubClient(ffnHtml: html);
      final proxy = _StubClient(ffnHtml: html);

      final content = await FicfetchClient(direct, proxyClient: proxy)
          .fetchContent(
            'https://www.fanfiction.net/s/5782108/1/',
            chapterDelay: Duration.zero,
          );

      expect(content.chapters, hasLength(5));
      final counts = [direct.siteRequests.length, proxy.siteRequests.length]
        ..sort();
      expect(counts, [1, 5], reason: 'the loser only sent the first page');
    });
  });

  group('downloadEpub', () {
    test('downloads EPUB bytes and metadata via FicHub', () async {
      final stub = _FichubOnlyClient();
      final client = FicfetchClient(stub);

      final epub = await client.downloadEpub(
        'https://archiveofourown.org/works/16957743',
      );

      expect(epub.bytes, [1, 2, 3, 4]);
      expect(epub.fileName, 'for as long as you need us - ballerinaroy.epub');
      expect(epub.metadata?.title, 'for as long as you need us');
      expect(stub.fichubRequests, isNotEmpty);
    });

    test('builds the EPUB itself when FicHub is unavailable', () async {
      final epub = await FicfetchClient(
        _FirstPartyOnlyClient(),
      ).downloadEpub('https://archiveofourown.org/works/16957743');

      final archive = ZipDecoder().decodeBytes(epub.bytes);
      expect(archive.files.first.name, 'mimetype');
      expect(
        archive.files.map((f) => f.name),
        contains('OEBPS/chapter_1.xhtml'),
      );
      expect(epub.fileName, 'for as long as you need us - ballerinaroy.epub');
      expect(epub.metadata?.title, 'for as long as you need us');
    });

    test('puts the supplied cover on the first-party EPUB', () async {
      final png = Uint8List.fromList([1, 2, 3]);

      final epub = await FicfetchClient(_FirstPartyOnlyClient()).downloadEpub(
        'https://archiveofourown.org/works/16957743',
        coverImage: png,
      );

      final archive = ZipDecoder().decodeBytes(epub.bytes);
      expect(archive.findFile('OEBPS/cover_ficfetch.png')!.content, png);
    });

    test('fails when both the scrape and FicHub fail', () {
      final down = _FichubOnlyClient();
      expect(
        FicfetchClient(
          _AllDownClient(),
        ).downloadEpub('https://archiveofourown.org/works/16957743'),
        throwsA(isA<FetchError>()),
      );
      expect(down.requests, isEmpty);
    });

    test('cancels the FFN crawl once FicHub has won', () async {
      final stub = _FichubOnlyFfnClient();

      final epub = await FicfetchClient(stub).downloadEpub(
        'https://www.fanfiction.net/s/5782108/1/',
        chapterDelay: const Duration(milliseconds: 20),
      );
      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(epub.bytes, [1, 2, 3, 4]);
      expect(
        stub.siteRequests,
        hasLength(1),
        reason: 'only the first page; chapters 2..n must not be requested',
      );
    });

    test('rejects unsupported URL', () async {
      final client = FicfetchClient(_StubClient());
      expect(
        () => client.downloadEpub('https://example.com/story/1'),
        throwsA(isA<UnsupportedUrlError>()),
      );
    });

    test('rejects invalid AO3 session token format', () async {
      final client = FicfetchClient(_StubClient());
      expect(
        () => client.downloadEpub(
          'https://archiveofourown.org/works/16957743',
          ao3SessionToken: 'bad;token',
        ),
        throwsA(isA<UnsupportedUrlError>()),
      );
    });

    test('forwards custom fichubUserAgent', () async {
      final stub = _StubClient();
      final client = FicfetchClient(stub);

      await client.downloadEpub(
        'https://archiveofourown.org/works/16957743',
        fichubUserAgent: 'custom-app/1.0 (+https://example.com)',
      );

      expect(
        stub.fichubUserAgents,
        contains('custom-app/1.0 (+https://example.com)'),
      );
    });

    test('routes through proxy client when provided', () async {
      final primary = _FichubOnlyClient();
      final proxy = _FichubOnlyClient();
      final client = FicfetchClient(primary, proxyClient: proxy);

      final epub = await client.downloadEpub(
        'https://archiveofourown.org/works/16957743',
      );

      expect(epub.bytes, [1, 2, 3, 4]);
      expect(proxy.fichubRequests, isNotEmpty);
      expect(primary.fichubRequests, isEmpty);
    });
  });

  group('without racing', () {
    const ao3Url = 'https://archiveofourown.org/works/16957743';

    test('does not ask FicHub when the site answers', () async {
      final stub = _StubClient();

      final meta = await FicfetchClient(
        stub,
      ).fetchMetadata(ao3Url, raceSources: false);

      expect(meta.title, 'for as long as you need us');
      expect(stub.fichubRequests, isEmpty);
    });

    test('falls back to FicHub when the site fails', () async {
      final sources = <FicSource>[];

      await FicfetchClient(
        _FichubOnlyClient(),
      ).fetchMetadata(ao3Url, raceSources: false, onSource: sources.add);

      expect(sources, [FicSource.fichub]);
    });

    test('does not ask the proxy when the direct client answers', () async {
      final proxy = _StubClient();

      await FicfetchClient(
        _StubClient(),
        proxyClient: proxy,
      ).fetchMetadata(ao3Url, raceSources: false, useFichub: false);

      expect(proxy.requests, isEmpty);
    });

    test('tries the proxy when the direct client fails', () async {
      final proxy = _StubClient();

      await FicfetchClient(
        _AllDownClient(),
        proxyClient: proxy,
      ).fetchMetadata(ao3Url, raceSources: false, useFichub: false);

      expect(proxy.siteRequests, isNotEmpty);
    });

    test('downloadEpub does not ask FicHub when the site answers', () async {
      final stub = _StubClient();

      await FicfetchClient(stub).downloadEpub(ao3Url, raceSources: false);

      expect(stub.fichubRequests, isEmpty);
    });

    test('downloadEpub falls back to FicHub when the site fails', () async {
      final epub = await FicfetchClient(
        _FichubOnlyClient(),
      ).downloadEpub(ao3Url, raceSources: false);

      expect(epub.bytes, [1, 2, 3, 4]);
    });

    test('fetchContent tries the proxy only after the direct client', () async {
      final proxy = _StubClient();

      await FicfetchClient(
        _StubClient(),
        proxyClient: proxy,
      ).fetchContent(ao3Url, raceSources: false);

      expect(proxy.requests, isEmpty);
    });
  });

  group('onSource', () {
    const ao3Url = 'https://archiveofourown.org/works/16957743';

    test('names FicHub when only FicHub answers', () async {
      final sources = <FicSource>[];
      final fichubOnly = FicfetchClient(_FichubOnlyClient());

      await fichubOnly.fetchMetadata(ao3Url, onSource: sources.add);
      await fichubOnly.downloadEpub(ao3Url, onSource: sources.add);

      expect(sources, [FicSource.fichub, FicSource.fichub]);
    });

    test('names the site when only the site answers', () async {
      final sources = <FicSource>[];
      final siteOnly = FicfetchClient(_FirstPartyOnlyClient());

      await siteOnly.fetchMetadata(ao3Url, onSource: sources.add);
      await siteOnly.fetchContent(ao3Url, onSource: sources.add);
      await siteOnly.downloadEpub(ao3Url, onSource: sources.add);

      expect(sources, List.filled(3, FicSource.direct));
    });

    test('names the proxy when the direct client is blocked', () async {
      final sources = <FicSource>[];
      final raced = FicfetchClient(
        _ChallengeClient(),
        proxyClient: _StubClient(),
      );

      await raced.fetchMetadata(
        'https://www.fanfiction.net/s/5782108/1/',
        useFichub: false,
        onSource: sources.add,
      );

      expect(sources, [FicSource.proxy]);
    });
  });
}

/// A FanFiction.net client that fails every site request and answers FicHub.
class _FichubOnlyFfnClient extends _StubClient {
  @override
  Future<StreamedResponse> send(BaseRequest request) {
    if (request.url.host == 'fichub.net') return super.send(request);
    requests.add(request.url);
    return Future.value(
      StreamedResponse(
        Stream.value(utf8.encode(_fixture('ffn_5782108.html'))),
        200,
      ),
    );
  }
}

/// Fails every request outright.
class _AllDownClient extends BaseClient {
  @override
  Future<StreamedResponse> send(BaseRequest request) =>
      Future.value(StreamedResponse(const Stream.empty(), 503));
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
    final body = _fixture('ffn_cloudflare_200.html');
    return StreamedResponse(
      Stream.value(body.codeUnits),
      200,
      contentLength: body.length,
      request: request,
    );
  }
}

/// AO3 refuses with a 418 while FicHub declines AO3 works with its `err -7`.
class _Ao3DownClient extends BaseClient {
  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    final isFichub = request.url.host == 'fichub.net';
    final body = isFichub
        ? jsonEncode({
            'err': -7,
            'ret': 5,
            'msg':
                'exports are unavailable for this fic, possibly due to author request',
          })
        : '';
    return StreamedResponse(
      Stream.value(utf8.encode(body)),
      isFichub ? 200 : 418,
      contentLength: utf8.encode(body).length,
      request: request,
    );
  }
}

/// Serves the FFN page shell FFN returns for an unknown story id.
class _DeletedStoryClient extends BaseClient {
  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    final body = _fixture('ffn_missing_story.html');
    return StreamedResponse(
      Stream.value(body.codeUnits),
      200,
      contentLength: body.length,
      request: request,
    );
  }
}
