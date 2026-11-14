import 'package:ficfetch/src/exceptions.dart';
import 'package:ficfetch/src/ffn/ffn_api_client.dart';
import 'package:ficfetch/src/ffn/ffn_models.dart';
import 'package:ficfetch/src/ficfetch_client.dart';
import 'package:ficfetch/src/models.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:test/test.dart';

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
  Future<FfnSession> login(String email, String password) async {
    calls.add('login:$email');
    return const FfnSession(tokenId: 'fresh', username: 'pen');
  }

  @override
  Future<FicMetadata> fetchMetadata(
    int storyId, {
    required String sessionToken,
  }) async {
    calls.add('metadata:$storyId:$sessionToken');
    if (error != null) throw error!;
    return _metadata;
  }

  @override
  Future<FicContent> downloadStory(
    int storyId, {
    required String sessionToken,
  }) async {
    calls.add('download:$storyId:$sessionToken');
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
      expect(api.calls, ['metadata:5782108:tok']);
    });

    test('never touches the app API without a token', () async {
      final api = _FakeFfnApi();
      await expectLater(
        clientWith(api).fetchMetadata(_ffnUrl),
        throwsA(isA<FetchError>()),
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
        throwsA(isA<FetchError>()),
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
      expect(api.calls, ['download:5782108:tok']);
      expect(httpRequests, isEmpty);
    });

    test('falls back to scraping when the app API is unreachable', () async {
      final api = _FakeFfnApi(error: const FetchError('tunnel down'));
      await expectLater(
        clientWith(api).fetchContent(_ffnUrl, ffnSessionToken: 'tok'),
        throwsA(isA<FetchError>()),
      );
      expect(api.calls, ['download:5782108:tok']);
      expect(httpRequests, isNotEmpty);
    });

    test('surfaces a rejected token instead of scraping', () async {
      final api = _FakeFfnApi(error: const AuthRequiredError('rejected'));
      await expectLater(
        clientWith(api).fetchContent(_ffnUrl, ffnSessionToken: 'tok'),
        throwsA(isA<AuthRequiredError>()),
      );
      expect(httpRequests, isEmpty);
    });
  });

  test('downloadEpub builds the EPUB from the app API download', () async {
    final epub = await clientWith(
      _FakeFfnApi(),
    ).downloadEpub(_ffnUrl, ffnSessionToken: 'tok');

    expect(epub.bytes.take(2), [0x50, 0x4B]);
  });

  test('loginFfn returns the app session', () async {
    final api = _FakeFfnApi();
    final session = await clientWith(
      api,
    ).loginFfn(email: 'a@b.c', password: 'pw');

    expect(session.tokenId, 'fresh');
    expect(api.calls, ['login:a@b.c']);
  });
}
