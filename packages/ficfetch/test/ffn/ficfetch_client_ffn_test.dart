import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:ficfetch/src/exceptions.dart';
import 'package:ficfetch/src/ffn/ffn_api_client.dart';
import 'package:ficfetch/src/ficfetch_client.dart';
import 'package:ficfetch/src/models.dart';
import 'package:ficfetch/src/scrapers/ffn.dart' show ffnScrapeChapterLimit;
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:test/test.dart';

import '../test_helper.dart';

const _metadata = FicMetadata(
  title: 'App Story',
  author: 'App Author',
  source: 'https://www.fanfiction.net/s/5782108',
  tags: [],
  site: Site.ffn,
  status: 'Completed',
);

class _FakeFfnApi implements FfnApiClient {
  _FakeFfnApi({this.error});

  final Object? error;
  final calls = <String>[];

  @override
  Future<String> login(String email, String password) async {
    calls.add('login:$email');
    return 'fresh';
  }

  @override
  Future<FicMetadata> fetchMetadata(
    String canonicalUrl, {
    required String sessionToken,
  }) async {
    calls.add('metadata:$canonicalUrl:$sessionToken');
    if (error != null) throw error!;
    return _metadata;
  }

  @override
  Future<FicContent> downloadStory(
    String canonicalUrl, {
    required String sessionToken,
  }) async {
    calls.add('download:$canonicalUrl:$sessionToken');
    if (error != null) throw error!;
    return const FicContent(
      metadata: _metadata,
      chapters: [Chapter(index: 1, title: 'One', html: '<p>Hi</p>')],
    );
  }
}

const _ffnUrl = 'https://www.fanfiction.net/s/5782108/1/Harry-Potter';

void main() {
  late List<Uri> httpRequests;
  late FicfetchClient Function(_FakeFfnApi) clientWith;

  setUp(() {
    httpRequests = [];
    clientWith = (api) => FicfetchClient(
      MockClient((request) async {
        httpRequests.add(request.url);
        return Response('nope', 404);
      }),
      ffnApi: api,
    );
  });

  group('fetchMetadata', () {
    test('uses the app API for FFN when a token is given', () async {
      final api = _FakeFfnApi();
      final meta = await clientWith(
        api,
      ).fetchMetadata(_ffnUrl, ffnSessionToken: 'tok');

      expect(meta.title, 'App Story');
      expect(api.calls, ['metadata:$_ffnUrl:tok']);
    });

    test('never touches the app API without a token', () async {
      final api = _FakeFfnApi();
      await expectLater(
        clientWith(api).fetchMetadata(_ffnUrl),
        throwsA(isA<FetchException>()),
      );
      expect(api.calls, isEmpty);
    });

    test('ignores the FFN token for other sites', () async {
      final api = _FakeFfnApi();
      await expectLater(
        clientWith(api).fetchMetadata(
          'https://archiveofourown.org/works/16957743',
          ffnSessionToken: 'tok',
        ),
        throwsA(isA<FetchException>()),
      );
      expect(api.calls, isEmpty);
    });
  });

  group('fetchContent', () {
    test('downloads the whole story through the app API', () async {
      final api = _FakeFfnApi();
      final content = await clientWith(
        api,
      ).fetchContent(_ffnUrl, ffnSessionToken: 'tok');

      expect(content.chapters.single.html, '<p>Hi</p>');
      expect(api.calls, ['download:$_ffnUrl:tok']);
      expect(httpRequests, isEmpty);
    });

    test('falls back to scraping when the app API is unreachable', () async {
      final api = _FakeFfnApi(error: const FetchException('tunnel down'));
      await expectLater(
        clientWith(api).fetchContent(_ffnUrl, ffnSessionToken: 'tok'),
        throwsA(isA<FetchException>()),
      );
      expect(api.calls, ['download:$_ffnUrl:tok']);
      expect(httpRequests, isNotEmpty);
    });

    test('surfaces a rejected token instead of scraping', () async {
      final api = _FakeFfnApi(error: const AuthRequiredException('rejected'));
      await expectLater(
        clientWith(api).fetchContent(_ffnUrl, ffnSessionToken: 'tok'),
        throwsA(isA<AuthRequiredException>()),
      );
      expect(httpRequests, isEmpty);
    });
  });

  group('scrape chapter limit', () {
    late List<Uri> siteRequests;
    FicfetchClient scraperFor(
      int chapters, {
      _FakeFfnApi? api,
      int? limit = ffnScrapeChapterLimit,
    }) {
      siteRequests = [];
      final html = ffnStoryWithChapters(chapters);
      return FicfetchClient(
        MockClient((request) async {
          siteRequests.add(request.url);
          return request.url.host.endsWith('fanfiction.net')
              ? Response(html, 200)
              : Response('nope', 404);
        }),
        ffnApi: api ?? _FakeFfnApi(),
        ffnScrapeLimit: limit,
      );
    }

    test('scrapes a story of any length when no limit is set', () async {
      final content = await scraperFor(
        ffnScrapeChapterLimit + 1,
        limit: null,
      ).fetchContent(_ffnUrl, chapterDelay: Duration.zero);

      expect(content.chapters, hasLength(ffnScrapeChapterLimit + 1));
    });

    test('refuses to scrape a longer story and stops after one page', () async {
      await expectLater(
        scraperFor(
          ffnScrapeChapterLimit + 1,
        ).fetchContent(_ffnUrl, chapterDelay: Duration.zero),
        throwsA(
          isA<ChapterLimitException>().having(
            (e) => e.message,
            'message',
            allOf(contains('16 chapters'), contains('login')),
          ),
        ),
      );
      expect(siteRequests, hasLength(1));
    });

    test('blames the app connection when a logged-in user hits it', () async {
      final api = _FakeFfnApi(error: const FetchException('tunnel down'));
      await expectLater(
        scraperFor(ffnScrapeChapterLimit + 1, api: api).fetchContent(
          _ffnUrl,
          ffnSessionToken: 'tok',
          chapterDelay: Duration.zero,
        ),
        throwsA(
          isA<ChapterLimitException>().having(
            (e) => e.message,
            'message',
            contains('app connection'),
          ),
        ),
      );
    });

    test('still scrapes a story exactly at the limit', () async {
      final content = await scraperFor(
        ffnScrapeChapterLimit,
      ).fetchContent(_ffnUrl, chapterDelay: Duration.zero);

      expect(content.chapters, hasLength(ffnScrapeChapterLimit));
    });
  });

  test('downloadEpub builds the EPUB from the app API download', () async {
    final epub = await clientWith(
      _FakeFfnApi(),
    ).downloadEpub(_ffnUrl, ffnSessionToken: 'tok');

    expect(epub.bytes.take(2), [0x50, 0x4B]);
  });

  test('downloadEpub puts the supplied cover on the app API EPUB', () async {
    final png = Uint8List.fromList([1, 2, 3]);

    final epub = await clientWith(
      _FakeFfnApi(),
    ).downloadEpub(_ffnUrl, ffnSessionToken: 'tok', coverImage: png);

    final archive = ZipDecoder().decodeBytes(epub.bytes);
    expect(archive.findFile('OEBPS/cover_ficfetch.png')!.content, png);
    expect(httpRequests.where((u) => u.host != 'fichub.net'), isEmpty);
  });

  group('without racing', () {
    test('asks the app first and leaves the site and FicHub alone', () async {
      final api = _FakeFfnApi();

      await clientWith(
        api,
      ).fetchMetadata(_ffnUrl, ffnSessionToken: 'tok', raceSources: false);

      expect(api.calls, ['metadata:$_ffnUrl:tok']);
      expect(httpRequests, isEmpty);
    });

    test('tries the site before FicHub when the app is down', () async {
      final api = _FakeFfnApi(error: const FetchException('tunnel down'));

      await expectLater(
        clientWith(
          api,
        ).fetchMetadata(_ffnUrl, ffnSessionToken: 'tok', raceSources: false),
        throwsA(isA<FetchException>()),
      );

      final hosts = httpRequests.map((u) => u.host).toList();
      expect(hosts.first, endsWith('fanfiction.net'));
      expect(hosts.last, 'fichub.net');
    });
  });

  test('a picked source is the only one asked', () async {
    final api = _FakeFfnApi();

    await expectLater(
      clientWith(api).fetchMetadata(
        _ffnUrl,
        ffnSessionToken: 'tok',
        source: FicSource.fichub,
      ),
      throwsA(isA<FetchException>()),
    );

    expect(api.calls, isEmpty);
    expect(httpRequests.map((u) => u.host).toSet(), {'fichub.net'});
  });

  group('onSource', () {
    test('names the app when it answers', () async {
      final sources = <FicSource>[];
      final client = clientWith(_FakeFfnApi());

      await client.fetchMetadata(
        _ffnUrl,
        ffnSessionToken: 'tok',
        onSource: sources.add,
      );
      await client.fetchContent(
        _ffnUrl,
        ffnSessionToken: 'tok',
        onSource: sources.add,
      );
      await client.downloadEpub(
        _ffnUrl,
        ffnSessionToken: 'tok',
        onSource: sources.add,
      );

      expect(sources, List.filled(3, FicSource.ffnApp));
    });

    test('names the site when the app is down and scraping serves', () async {
      final sources = <FicSource>[];
      final client = FicfetchClient(
        MockClient(
          (request) async => request.url.host.endsWith('fanfiction.net')
              ? Response(ffnStoryWithChapters(1), 200)
              : Response('nope', 404),
        ),
        ffnApi: _FakeFfnApi(error: const FetchException('tunnel down')),
      );

      await client.fetchContent(
        _ffnUrl,
        ffnSessionToken: 'tok',
        chapterDelay: Duration.zero,
        onSource: sources.add,
      );

      expect(sources, [FicSource.direct]);
    });
  });

  test('loginFfn returns the app session', () async {
    final api = _FakeFfnApi();
    final session = await clientWith(
      api,
    ).loginFfn(email: 'a@b.c', password: 'pw');

    expect(session, 'fresh');
    expect(api.calls, ['login:a@b.c']);
  });
}
