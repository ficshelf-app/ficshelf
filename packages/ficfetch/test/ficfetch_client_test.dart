import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:test/test.dart';

import 'package:ficfetch/src/ficfetch_client.dart';
import 'package:ficfetch/src/exceptions.dart';
import 'package:ficfetch/src/models.dart';
import 'package:ficfetch/src/scrapers/fichub.dart';
import 'test_helper.dart';

typedef _Handler = Response Function(Request request);

/// A [MockClient] that answers `fichub.net` with [fichub] and every other host
/// with [site], recording each request.
///
/// Dispatching on the host is load-bearing: the FicHub URL carries the fic's
/// own URL in its `q` parameter, so matching on the whole URL would answer the
/// FicHub call with the site's fixture.
class _Stub extends MockClient {
  _Stub._(this.requests, super.fn);

  factory _Stub({_Handler? site, _Handler? fichub}) {
    final requests = <Request>[];
    final siteHandler = site ?? _sites();
    final fichubHandler = fichub ?? _fichub();
    return _Stub._(requests, (request) async {
      requests.add(request);
      return (_isFichub(request) ? fichubHandler : siteHandler)(request);
    });
  }

  final List<Request> requests;
  int closed = 0;

  List<Uri> get siteRequests => [
    for (final r in requests)
      if (!_isFichub(r)) r.url,
  ];

  /// The FicHub API calls, without the EPUB file download that follows one.
  List<Request> get _fichubQueries => [
    for (final r in requests)
      if (_isFichub(r) && r.url.queryParameters.containsKey('q')) r,
  ];

  /// The fic URL of every FicHub query, in order.
  List<Uri> get fichubRequests => [
    for (final r in _fichubQueries) Uri.parse(r.url.queryParameters['q']!),
  ];

  List<String?> get fichubUserAgents => [
    for (final r in _fichubQueries) r.headers['user-agent'],
  ];

  @override
  void close() => closed++;
}

bool _isFichub(Request request) => request.url.host == 'fichub.net';

Response _utf8(String body, [int status = 200]) =>
    Response.bytes(utf8.encode(body), status);

_Handler _status(int code) =>
    (_) => Response('', code);

_Handler _page(String name) =>
    (_) => _utf8(fixture(name));

/// A Cloudflare interstitial served with HTTP 200.
final _challenge = _page('ffn_cloudflare.html');

_Handler _sites({String? ffnHtml}) => (request) {
  final url = request.url.toString();
  if (url.contains('archiveofourown.org')) {
    return _utf8(fixture('ao3_16957743.html'));
  }
  if (url.contains('fanfiction.net')) {
    return _utf8(ffnHtml ?? fixture('ffn_5782108.html'));
  }
  if (url.contains('viewuser.php')) {
    return _utf8(fixture('siye_author_130812.html'));
  }
  if (url.contains('siye.co.uk')) return _utf8(fixture('siye_130812.html'));
  if (url.contains('wattpad.com')) {
    return _utf8(fixture('wattpad_43890942.json'));
  }
  return _utf8('Not Found', 404);
};

/// FicHub's API, answering metadata with [meta] instead of the captured
/// payload matching the queried fic.
_Handler _fichub({String? meta}) => (request) {
  final path = request.url.path;
  if (path.contains('.epub') || path.contains('/cache/')) {
    return Response.bytes([1, 2, 3, 4], 200);
  }
  if (path == '/api/v0/epub') return _utf8(fixture('fichub_epub.json'));
  final query = request.url.queryParameters['q'] ?? '';
  return _utf8(fixture(meta ?? _fichubFixtureName(query)));
};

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

/// Cloudflare blocks the fanfiction site, but FicHub — a different host — is
/// answered normally, so FicHub is the only contestant that can rescue it.
_Stub _blocked() => _Stub(site: _challenge);

/// Every fanfiction site answers 503 while FicHub is served normally.
_Stub _fichubOnly() => _Stub(site: _status(503));

/// FicHub is down, so only the first-party scrape can win.
_Stub _firstPartyOnly() => _Stub(fichub: _status(500));

_Stub _allDown() => _Stub(site: _status(503), fichub: _status(503));

/// Every host, FicHub included, serves a Cloudflare challenge.
_Stub _challenged() => _Stub(site: _challenge, fichub: _challenge);

/// Every host serves the page shell FFN returns for an unknown story id.
_Stub _deletedStory() {
  final shell = _page('ffn_missing_story.html');
  return _Stub(site: shell, fichub: shell);
}

typedef _Call =
    Future<Object> Function(FicfetchClient client, String url, String? token);

void main() {
  late FicfetchClient client;

  setUp(() {
    client = FicfetchClient(_Stub());
  });

  for (final (url, title, site) in const [
    (
      'https://archiveofourown.org/works/16957743',
      'for as long as you need us',
      Site.ao3,
    ),
    (
      'https://www.fanfiction.net/s/5782108/1/',
      'Harry Potter and the Methods of Rationality',
      Site.ffn,
    ),
    (
      'https://siye.co.uk/viewstory.php?sid=130812',
      'What the Room Required',
      Site.siye,
    ),
    (
      'https://www.wattpad.com/story/43890942',
      'How You Get the Girl |Harry Potter|',
      Site.wattpad,
    ),
  ]) {
    test('fetches ${site.name} metadata', () async {
      final meta = await client.fetchMetadata(url);
      expect(meta.title, title);
      expect(meta.site, site);
    });
  }

  for (final (name, call) in <(String, _Call)>[
    (
      'fetchMetadata',
      (client, url, token) => client.fetchMetadata(url, ao3SessionToken: token),
    ),
    (
      'downloadEpub',
      (client, url, token) => client.downloadEpub(url, ao3SessionToken: token),
    ),
  ]) {
    test('$name rejects unsupported URL', () {
      expect(
        call(client, 'https://example.com/story/1', null),
        throwsA(isA<UnsupportedUrlException>()),
      );
    });

    test('$name rejects invalid AO3 session token format', () {
      expect(
        call(client, 'https://archiveofourown.org/works/12345', 'bad;token'),
        throwsA(isA<AuthRequiredException>()),
      );
    });
  }

  test('ignores AO3 session token on non-AO3 URL', () async {
    // Session tokens are silently ignored for non-AO3 sites.
    final meta = await client.fetchMetadata(
      'https://www.fanfiction.net/s/5782108/1/',
      ao3SessionToken: 'abc123',
    );
    expect(meta.site, Site.ffn);
  });

  test('reports a challenge as FetchException, never StoryNotFound', () async {
    // The contract that matters to callers: a Cloudflare challenge must not
    // be reported as a missing story, or callers will cache away a live fic.
    // The CLI maps this to exit code 1 (fetch_error), not 3 (not_found).
    final challenged = FicfetchClient(_challenged());

    await expectLater(
      challenged.fetchMetadata('https://www.fanfiction.net/s/13361948/1/'),
      throwsA(isA<FetchException>()),
    );
    await expectLater(
      challenged.fetchMetadata('https://www.fanfiction.net/s/13361948/1/'),
      throwsA(isNot(isA<StoryNotFoundException>())),
    );
  });

  test('reports a genuinely deleted FFN story as not found', () async {
    final deleted = FicfetchClient(_deletedStory());

    await expectLater(
      deleted.fetchMetadata('https://www.fanfiction.net/s/13676003/1/'),
      throwsA(isA<StoryNotFoundException>()),
    );
  });

  group('close()', () {
    test('closes both the primary and proxy clients', () {
      final primary = _Stub();
      final proxy = _Stub();
      FicfetchClient(primary, proxyClient: proxy).close();

      expect(primary.closed, 1);
      expect(proxy.closed, 1);
    });

    test('is safe to call twice', () {
      final primary = _Stub();
      final owned = FicfetchClient(primary);
      owned.close();
      owned.close();
      expect(primary.closed, 2);
    });
  });

  group('racing clients', () {
    test('prefers a definitive error over a transient FetchException', () async {
      // The direct client is blocked (FetchException); the proxy knows the story
      // is gone. Reporting "blocked" would send the caller down the retry
      // path forever instead of telling them the story does not exist.
      final raced = FicfetchClient(_challenged(), proxyClient: _deletedStory());

      await expectLater(
        raced.fetchMetadata('https://www.fanfiction.net/s/13361948/1/'),
        throwsA(isA<StoryNotFoundException>()),
      );
    });

    test('reports AO3 being down, not FicHub declining the fic', () async {
      // AO3 answers 418 while it is down; FicHub answers instantly that it
      // won't serve AO3 works. The caller can act on the first, not the second.
      await expectLater(
        FicfetchClient(
          _Stub(
            site: _status(418),
            fichub: (_) => _utf8(
              jsonEncode({
                'err': -7,
                'ret': 5,
                'msg':
                    'exports are unavailable for this fic, possibly due to '
                    'author request',
              }),
            ),
          ),
        ).fetchMetadata('https://archiveofourown.org/works/16957743'),
        throwsA(
          isA<FetchException>()
              .having((e) => e.statusCode, 'statusCode', 418)
              .having((e) => e.site, 'site', Site.ao3)
              .having((e) => e.declined, 'declined', isFalse),
        ),
      );
    });

    test('a blocked direct client does not mask the proxy', () async {
      final raced = FicfetchClient(_challenged(), proxyClient: _Stub());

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
      final direct = _Stub();
      final proxy = _Stub();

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
        final direct = _Stub();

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
      final blocked = _blocked();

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
      final blocked = _blocked();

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
        final blocked = _blocked();

        await expectLater(
          FicfetchClient(
            blocked,
          ).fetchMetadata('https://www.fanfiction.net/s/13676003/1/'),
          throwsA(
            isA<FetchException>().having(
              (e) => e,
              'is not a StoryNotFoundException',
              isNot(isA<StoryNotFoundException>()),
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
        // FicHub reports the fic as unproducible. A StoryNotFoundException must not
        // escape just because the third party doubted it.
        final stub = _Stub(fichub: _fichub(meta: 'fichub_not_found.json'));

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
      final stub = _Stub();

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

    test('is never asked about Wattpad, which it does not support', () async {
      final stub = _Stub();

      final meta = await FicfetchClient(
        stub,
      ).fetchMetadata('https://www.wattpad.com/story/43890942');

      expect(meta.site, Site.wattpad);
      expect(stub.fichubRequests, isEmpty);
    });

    test('is never asked for metadata when disabled', () async {
      final stub = _Stub();

      final meta = await FicfetchClient(stub).fetchMetadata(
        'https://www.fanfiction.net/s/5782108/1/',
        useFichub: false,
      );

      expect(meta.site, Site.ffn);
      expect(stub.fichubRequests, isEmpty);
    });

    test('cannot rescue an EPUB download when disabled', () async {
      final stub = _fichubOnly();

      await expectLater(
        FicfetchClient(stub).downloadEpub(
          'https://archiveofourown.org/works/16957743',
          useFichub: false,
        ),
        throwsA(isA<FetchException>()),
      );
      expect(stub.fichubRequests, isEmpty);
    });

    test('still builds the EPUB itself when disabled', () async {
      final stub = _firstPartyOnly();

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
      final stub = _Stub();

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
        _Stub(),
        proxyClient: _Stub(),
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
          _blocked(),
          proxyClient: _blocked(),
          debugLog: log.add,
        ).fetchMetadata('https://www.fanfiction.net/s/13361948/1/'),
        throwsA(isA<FetchException>()),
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
          _blocked(),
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
        _Stub(),
      ).fetchMetadata('https://www.fanfiction.net/s/5782108/1/');
      expect(meta.title, 'Harry Potter and the Methods of Rationality');
    });
  });

  group('fetchContent', () {
    test('fetches AO3 as one full-work request', () async {
      final stub = _Stub();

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
      final direct = _Stub();
      final proxy = _Stub();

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
      final direct = _Stub(site: _sites(ffnHtml: html));
      final proxy = _Stub(site: _sites(ffnHtml: html));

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
      final stub = _fichubOnly();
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
        _firstPartyOnly(),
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

      final epub = await FicfetchClient(_firstPartyOnly()).downloadEpub(
        'https://archiveofourown.org/works/16957743',
        coverImage: png,
      );

      final archive = ZipDecoder().decodeBytes(epub.bytes);
      expect(archive.findFile('OEBPS/cover_ficfetch.png')!.content, png);
    });

    test('fails when both the scrape and FicHub fail', () {
      expect(
        FicfetchClient(
          _allDown(),
        ).downloadEpub('https://archiveofourown.org/works/16957743'),
        throwsA(isA<FetchException>()),
      );
    });

    test('cancels the FFN crawl once FicHub has won', () async {
      final stub = _Stub(site: _page('ffn_5782108.html'));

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

    test('forwards custom fichubUserAgent', () async {
      final stub = _Stub();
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
      final primary = _fichubOnly();
      final proxy = _fichubOnly();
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
      final stub = _Stub();

      final meta = await FicfetchClient(
        stub,
      ).fetchMetadata(ao3Url, raceSources: false);

      expect(meta.title, 'for as long as you need us');
      expect(stub.fichubRequests, isEmpty);
    });

    test('falls back to FicHub when the site fails', () async {
      final sources = <FicSource>[];

      await FicfetchClient(
        _fichubOnly(),
      ).fetchMetadata(ao3Url, raceSources: false, onSource: sources.add);

      expect(sources, [FicSource.fichub]);
    });

    test('does not ask the proxy when the direct client answers', () async {
      final proxy = _Stub();

      await FicfetchClient(
        _Stub(),
        proxyClient: proxy,
      ).fetchMetadata(ao3Url, raceSources: false, useFichub: false);

      expect(proxy.requests, isEmpty);
    });

    test('tries the proxy when the direct client fails', () async {
      final proxy = _Stub();

      await FicfetchClient(
        _allDown(),
        proxyClient: proxy,
      ).fetchMetadata(ao3Url, raceSources: false, useFichub: false);

      expect(proxy.siteRequests, isNotEmpty);
    });

    test('downloadEpub does not ask FicHub when the site answers', () async {
      final stub = _Stub();

      await FicfetchClient(stub).downloadEpub(ao3Url, raceSources: false);

      expect(stub.fichubRequests, isEmpty);
    });

    test('downloadEpub falls back to FicHub when the site fails', () async {
      final epub = await FicfetchClient(
        _fichubOnly(),
      ).downloadEpub(ao3Url, raceSources: false);

      expect(epub.bytes, [1, 2, 3, 4]);
    });

    test('fetchContent tries the proxy only after the direct client', () async {
      final proxy = _Stub();

      await FicfetchClient(
        _Stub(),
        proxyClient: proxy,
      ).fetchContent(ao3Url, raceSources: false);

      expect(proxy.requests, isEmpty);
    });
  });

  group('onSource', () {
    const ao3Url = 'https://archiveofourown.org/works/16957743';

    test('names FicHub when only FicHub answers', () async {
      final sources = <FicSource>[];
      final fichubOnly = FicfetchClient(_fichubOnly());

      await fichubOnly.fetchMetadata(ao3Url, onSource: sources.add);
      await fichubOnly.downloadEpub(ao3Url, onSource: sources.add);

      expect(sources, [FicSource.fichub, FicSource.fichub]);
    });

    test('names the site when only the site answers', () async {
      final sources = <FicSource>[];
      final siteOnly = FicfetchClient(_firstPartyOnly());

      await siteOnly.fetchMetadata(ao3Url, onSource: sources.add);
      await siteOnly.fetchContent(ao3Url, onSource: sources.add);
      await siteOnly.downloadEpub(ao3Url, onSource: sources.add);

      expect(sources, List.filled(3, FicSource.direct));
    });

    test('names the proxy when the direct client is blocked', () async {
      final sources = <FicSource>[];
      final raced = FicfetchClient(_challenged(), proxyClient: _Stub());

      await raced.fetchMetadata(
        'https://www.fanfiction.net/s/5782108/1/',
        useFichub: false,
        onSource: sources.add,
      );

      expect(sources, [FicSource.proxy]);
    });
  });
}
