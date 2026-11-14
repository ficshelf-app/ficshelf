import 'dart:convert';

import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/core/utils/downloads.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/metadata_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mockito/mockito.dart';

/// A [FicfetchClient] that returns a fixed [FicMetadata] response.
class FakeFicfetchClient extends FicfetchClient {
  new([this._nextResult]) : super(MockClient((_) async => http.Response('', 500)));
  final FicMetadata? _nextResult;
  String? lastUrl;
  String? lastSessionToken;
  int loginCalls = 0;
  Ao3AuthSession? loginResult;
  Exception? nextFetchError;
  int fetchCalls = 0;
  Exception? nextDownloadError;
  int downloadCalls = 0;
  FicEpub? nextEpubResult;
  String? lastFfnSessionToken;
  bool? lastUseFichub;
  bool? lastRaceSources;
  FicSource source = FicSource.website;
  int ffnLoginCalls = 0;
  Exception? ffnLoginError;

  @override
  Future<String> loginFfn({required String email, required String password}) async {
    ffnLoginCalls++;
    if (ffnLoginError != null) throw ffnLoginError!;
    return 'ffn-token-$email';
  }

  @override
  Future<FicMetadata> fetchMetadata(
    String url, {
    String? ao3SessionToken,
    String? ffnSessionToken,
    Map<String, String>? headers,
    String? fichubUserAgent,
    bool useFichub = true,
    void Function(FicSource source)? onSource,
    bool raceSources = true,
  }) async {
    fetchCalls++;
    onSource?.call(source);
    lastRaceSources = raceSources;
    lastUseFichub = useFichub;
    lastUrl = url;
    lastSessionToken = ao3SessionToken;
    lastFfnSessionToken = ffnSessionToken;
    if (nextFetchError != null) {
      final err = nextFetchError!;
      nextFetchError = null;
      throw err;
    }
    return _nextResult!;
  }

  @override
  Future<FicEpub> downloadEpub(
    String url, {
    String? ao3SessionToken,
    String? ffnSessionToken,
    Map<String, String>? headers,
    String? fichubUserAgent,
    bool useFichub = true,
    Duration chapterDelay = const Duration(seconds: 1),
    Uint8List? coverImage,
    void Function(FicSource source)? onSource,
    bool raceSources = true,
  }) async {
    downloadCalls++;
    onSource?.call(source);
    lastRaceSources = raceSources;
    lastUseFichub = useFichub;
    lastUrl = url;
    lastSessionToken = ao3SessionToken;
    lastFfnSessionToken = ffnSessionToken;
    if (nextDownloadError != null) {
      final err = nextDownloadError!;
      nextDownloadError = null;
      throw err;
    }
    return nextEpubResult ?? FicEpub(bytes: Uint8List.fromList([1, 2, 3]), fileName: 'Test.epub');
  }

  @override
  Future<Ao3AuthSession> loginAo3({
    required String username,
    required String password,
    bool rememberMe = true,
  }) async {
    loginCalls++;
    return loginResult ?? Ao3AuthSession(sessionToken: 'token-$username', username: username);
  }
}

class RecordingFileSaver {
  String? lastName;
  Uint8List? lastBytes;
  String? result;

  Future<String?> call({
    required String name,
    required Uint8List bytes,
    required String fileExtension,
  }) async {
    lastName = '$name.$fileExtension';
    lastBytes = bytes;
    return result;
  }
}

class _NoSessionSettings extends Mock implements Settings {
  @override
  final ValueNotifier<bool> fichubEnabled = ValueNotifier(true);

  @override
  final ValueNotifier<bool> raceSources = ValueNotifier(true);

  @override
  Future<String?> readAo3Session() async => null;

  @override
  Future<({String username, String password})?> readAo3Credentials() async => null;

  @override
  Future<String?> readFfnSession() async => null;

  @override
  Future<({String email, String password})?> readFfnCredentials() async => null;
}

class _StaticSessionSettings extends Mock implements Settings {
  new(this.value);
  final String value;

  @override
  final ValueNotifier<bool> fichubEnabled = ValueNotifier(true);

  @override
  final ValueNotifier<bool> raceSources = ValueNotifier(true);

  @override
  Future<String?> readAo3Session() async => value;

  @override
  Future<({String username, String password})?> readAo3Credentials() async => null;

  @override
  Future<String?> readFfnSession() async => null;

  @override
  Future<({String email, String password})?> readFfnCredentials() async => null;
}

class _FakeSettings extends Mock implements Settings {
  @override
  final ValueNotifier<bool> fichubEnabled = ValueNotifier(true);

  @override
  final ValueNotifier<bool> raceSources = ValueNotifier(true);

  String? session;
  ({String username, String password})? credentials;
  String? savedUser;

  @override
  Future<String?> readAo3Session() async => session;

  @override
  Future<void> saveAo3Session(String value, [String? username]) async {
    session = value;
    if (username != null) savedUser = username;
  }

  @override
  Future<({String username, String password})?> readAo3Credentials() async => credentials;

  @override
  Future<void> saveAo3Credentials({required String username, required String password}) async {
    credentials = (username: username, password: password);
    savedUser = username;
  }

  String? ffnSession;
  ({String email, String password})? ffnCredentials;
  String? ffnSavedUser;

  @override
  Future<String?> readFfnSession() async => ffnSession;

  @override
  Future<void> saveFfnSession(String token) async {
    ffnSession = token;
  }

  @override
  Future<void> clearFfn() async {
    ffnSession = null;
    ffnCredentials = null;
  }

  @override
  Future<({String email, String password})?> readFfnCredentials() async => ffnCredentials;

  @override
  Future<void> saveFfnCredentials({required String email, required String password}) async {
    ffnCredentials = (email: email, password: password);
    ffnSavedUser = email;
  }
}

void main() {
  late RecordingFileSaver fileSaver;

  setUp(() async {
    await dotenv.load(isOptional: true);
    fileSaver = RecordingFileSaver();
    getIt.registerSingleton<Settings>(_NoSessionSettings());
  });

  tearDown(() async {
    await getIt.reset();
  });

  group('MetadataService', () {
    test('fetchFicMetadata maps FicMetadata payloads to Meta', () async {
      const fakeResult = FicMetadata(
        title: 'Example Fic',
        author: 'Author',
        source: 'https://archiveofourown.org/works/1',
        wordCount: 1234,
        chapterCount: 12,
        createdDate: '2024-01-01',
        updatedDate: '2024-01-02',
        status: 'Completed',
        tags: ['Fandom', 'Hero'],
        description: 'Summary',
        site: Site.ao3,
      );
      final fakeClient = FakeFicfetchClient(fakeResult);
      final service = MetadataService(_NoSessionSettings(), fakeClient, fileSaver.call);

      final meta = await service.fetchFicMetadata(Uri.parse('https://archiveofourown.org/works/1'));

      expect(meta.title, 'Example Fic');
      expect(meta.author, 'Author');
      expect(meta.tags, containsAll(['Fandom', 'Hero']));
      expect(meta.source, 'https://archiveofourown.org/works/1');
      expect(meta.words, 1234);
      expect(meta.chapters, 12);
      expect(meta.status, 'complete');
      expect(meta.description, 'Summary');
    });

    test('fetchFicMetadata forwards AO3 session token to ficfetch', () async {
      const fakeResult = FicMetadata(
        title: 'Restricted',
        author: 'Author',
        source: 'https://archiveofourown.org/works/42',
        wordCount: 1,
        chapterCount: 1,
        status: 'Ongoing',
        tags: [],
        site: Site.ao3,
      );
      final fakeClient = FakeFicfetchClient(fakeResult);
      final service = MetadataService(
        _StaticSessionSettings('my-session'),
        fakeClient,
        fileSaver.call,
      );

      await service.fetchFicMetadata(Uri.parse('https://archiveofourown.org/works/42'));

      expect(fakeClient.lastSessionToken, 'my-session');
    });

    test('fetching and downloading honour the FicHub setting', () async {
      final fakeSettings = _FakeSettings();
      final fakeClient = FakeFicfetchClient(
        const FicMetadata(
          title: 'T',
          author: 'A',
          source: 'https://archiveofourown.org/works/3',
          tags: [],
          status: 'Ongoing',
          site: Site.ao3,
        ),
      );
      final service = MetadataService(fakeSettings, fakeClient, fileSaver.call);
      final uri = Uri.parse('https://archiveofourown.org/works/3');

      await service.fetchFicMetadata(uri);
      expect(fakeClient.lastUseFichub, true);

      fakeSettings.fichubEnabled.value = false;
      await service.fetchFicMetadata(uri);
      expect(fakeClient.lastUseFichub, false);

      await service.downloadFic(uri);
      expect(fakeClient.lastUseFichub, false);
    });

    test('fetching and downloading honour the race setting', () async {
      final fakeSettings = _FakeSettings();
      final fakeClient = FakeFicfetchClient(
        const FicMetadata(
          title: 'T',
          author: 'A',
          source: 'https://archiveofourown.org/works/3',
          tags: [],
          status: 'Ongoing',
          site: Site.ao3,
        ),
      );
      final service = MetadataService(fakeSettings, fakeClient, fileSaver.call);
      final uri = Uri.parse('https://archiveofourown.org/works/3');

      await service.fetchFicMetadata(uri);
      expect(fakeClient.lastRaceSources, true);

      fakeSettings.raceSources.value = false;
      await service.fetchFicMetadata(uri);
      expect(fakeClient.lastRaceSources, false);

      await service.downloadFic(uri);
      expect(fakeClient.lastRaceSources, false);
    });

    test('reports which source answered a fetch and a download', () async {
      final fakeClient = FakeFicfetchClient(
        const FicMetadata(
          title: 'T',
          author: 'A',
          source: 'https://archiveofourown.org/works/3',
          tags: [],
          status: 'Ongoing',
          site: Site.ao3,
        ),
      )..source = FicSource.fichub;
      final service = MetadataService(_FakeSettings(), fakeClient, fileSaver.call);
      final uri = Uri.parse('https://archiveofourown.org/works/3');
      final sources = <FicSource>[];

      await service.fetchFicMetadata(uri, onSource: sources.add);
      await service.downloadFic(uri, onSource: sources.add);
      await service.downloadFic(uri, onSource: sources.add);

      expect(sources, [
        FicSource.fichub,
        FicSource.fichub,
      ], reason: 'the cached download is silent');
    });

    test('fetchFicMetadata passes null session when no AO3 session', () async {
      const fakeResult = FicMetadata(
        title: 'Open',
        author: 'Author',
        source: 'https://archiveofourown.org/works/7',
        wordCount: 1,
        chapterCount: 1,
        status: 'Ongoing',
        tags: [],
        site: Site.ao3,
      );
      final fakeClient = FakeFicfetchClient(fakeResult);
      final service = MetadataService(_NoSessionSettings(), fakeClient, fileSaver.call);

      await service.fetchFicMetadata(Uri.parse('https://archiveofourown.org/works/7'));

      expect(fakeClient.lastSessionToken, isNull);
    });

    test('downloadFic returns a sanitized downloaded fic without saving it', () async {
      final mockHttp = MockClient((request) async {
        if (request.url.path.contains('/api/v0/epub')) {
          return http.Response(
            jsonEncode({
              'err': 0,
              'epub_url': '/download/123.epub',
              'meta': {'title': 'Bad/Title', 'author': 'Bad:Author'},
            }),
            200,
          );
        }
        return http.Response.bytes(Uint8List.fromList([1, 2, 3, 4]), 200);
      });

      final service = MetadataService(getIt<Settings>(), FicfetchClient(mockHttp), fileSaver.call);

      final downloaded = await service.downloadFic(
        Uri.parse('https://archiveofourown.org/works/2'),
      );

      expect(downloaded.fileName.endsWith('.epub'), true);
      expect(downloaded.fileName.contains('/'), false);
      expect(downloaded.fileName.contains(':'), false);
      expect(fileSaver.lastName, isNull);
      expect(fileSaver.lastBytes, isNull);
    });

    test('saveDownloadedFic writes the downloaded fic with the expected file name', () async {
      final dummyClient = MockClient((_) async => http.Response('', 500));
      final service = MetadataService(
        getIt<Settings>(),
        FicfetchClient(dummyClient),
        fileSaver.call,
      );
      fileSaver.result = '/tmp/downloaded.epub';

      final path = await service.saveDownloadedFic(
        DownloadedFic(bytes: Uint8List.fromList([1, 2, 3, 4]), fileName: 'Bad Title - Author.epub'),
      );

      expect(path, '/tmp/downloaded.epub');
      expect(fileSaver.lastName, 'Bad Title - Author.epub');
      expect(fileSaver.lastBytes, Uint8List.fromList([1, 2, 3, 4]));
    });

    test('saveDownloadedFic returns null when saving is cancelled', () async {
      final dummyClient = MockClient((_) async => http.Response('', 500));
      final service = MetadataService(
        getIt<Settings>(),
        FicfetchClient(dummyClient),
        fileSaver.call,
      );

      final path = await service.saveDownloadedFic(
        DownloadedFic(bytes: Uint8List.fromList([9, 8, 7]), fileName: 'Title - Author.epub'),
      );

      expect(path, isNull);
      expect(fileSaver.lastName, 'Title - Author.epub');
      expect(fileSaver.lastBytes, Uint8List.fromList([9, 8, 7]));
    });

    test('loginAo3 authenticates with ficfetch and persists credentials and session', () async {
      final fakeSettings = _FakeSettings();
      final fakeClient = FakeFicfetchClient();
      final service = MetadataService(fakeSettings, fakeClient, fileSaver.call);

      final session = await service.loginAo3(username: 'myuser', password: 'mypassword');

      expect(session.sessionToken, 'token-myuser');
      expect(fakeSettings.session, 'token-myuser');
      expect(fakeSettings.savedUser, 'myuser');
      expect(fakeSettings.credentials, (username: 'myuser', password: 'mypassword'));
      expect(fakeClient.loginCalls, 1);
    });

    test(
      'fetchFicMetadata automatically re-authenticates and retries on AuthRequiredError',
      () async {
        final fakeSettings = _FakeSettings()
          ..session = 'stale-token'
          ..credentials = (username: 'myuser', password: 'mypassword');

        const fakeResult = FicMetadata(
          title: 'Restricted Fic',
          author: 'Author',
          source: 'https://archiveofourown.org/works/99',
          wordCount: 1000,
          chapterCount: 5,
          createdDate: '2024-01-01',
          status: 'Completed',
          tags: [],
          site: Site.ao3,
        );

        final fakeClient = FakeFicfetchClient(fakeResult)
          ..nextFetchError = const AuthRequiredError('Session expired');

        final service = MetadataService(fakeSettings, fakeClient, fileSaver.call);

        final meta = await service.fetchFicMetadata(
          Uri.parse('https://archiveofourown.org/works/99'),
        );

        expect(meta.title, 'Restricted Fic');
        expect(fakeClient.fetchCalls, 2);
        expect(fakeClient.loginCalls, 1);
        expect(fakeSettings.session, 'token-myuser');
        expect(fakeClient.lastSessionToken, 'token-myuser');
      },
    );

    test('fetchFicMetadata rethrows AuthRequiredError when no credentials exist', () async {
      final fakeSettings = _FakeSettings()..session = 'expired-token';

      const fakeResult = FicMetadata(
        title: 'Restricted Fic',
        author: 'Author',
        source: 'https://archiveofourown.org/works/99',
        tags: [],
        status: 'Ongoing',
        site: Site.ao3,
      );

      final fakeClient = FakeFicfetchClient(fakeResult)
        ..nextFetchError = const AuthRequiredError('Session expired');

      final service = MetadataService(fakeSettings, fakeClient, fileSaver.call);

      await expectLater(
        service.fetchFicMetadata(Uri.parse('https://archiveofourown.org/works/99')),
        throwsA(isA<AuthRequiredError>()),
      );
      expect(fakeClient.fetchCalls, 1);
      expect(fakeClient.loginCalls, 0);
    });

    test('downloadFic automatically re-authenticates and retries on AuthRequiredError', () async {
      final fakeSettings = _FakeSettings()
        ..session = 'stale-token'
        ..credentials = (username: 'myuser', password: 'mypassword');

      final fakeClient = FakeFicfetchClient()
        ..nextDownloadError = const AuthRequiredError('Session expired')
        ..nextEpubResult = FicEpub(
          bytes: Uint8List.fromList([1, 2, 3]),
          fileName: 'Secret Fic.epub',
        );

      final service = MetadataService(fakeSettings, fakeClient, fileSaver.call);

      final download = await service.downloadFic(Uri.parse('https://archiveofourown.org/works/55'));

      expect(download.fileName, 'Secret Fic.epub');
      expect(fakeClient.downloadCalls, 2);
      expect(fakeClient.loginCalls, 1);
      expect(fakeSettings.session, 'token-myuser');
    });

    group('FanFiction.net', () {
      final ffnUri = Uri.parse('https://www.fanfiction.net/s/5782108/1/Story');
      const ffnResult = FicMetadata(
        title: 'App Story',
        author: 'Author',
        source: 'https://www.fanfiction.net/s/5782108',
        tags: [],
        status: 'Completed',
        site: Site.ffn,
      );

      test('loginFfn authenticates and persists credentials, session and login email', () async {
        final fakeSettings = _FakeSettings();
        final fakeClient = FakeFicfetchClient();
        final service = MetadataService(fakeSettings, fakeClient, fileSaver.call);

        final session = await service.loginFfn(email: 'me@example.com', password: 'pw');

        expect(session, 'ffn-token-me@example.com');
        expect(fakeSettings.ffnSession, 'ffn-token-me@example.com');
        expect(fakeSettings.ffnSavedUser, 'me@example.com');
        expect(fakeSettings.ffnCredentials, (email: 'me@example.com', password: 'pw'));
      });

      test('loginFfn does not persist anything when the login fails', () async {
        final fakeSettings = _FakeSettings();
        final fakeClient = FakeFicfetchClient()..ffnLoginError = const AuthFailedError('nope');
        final service = MetadataService(fakeSettings, fakeClient, fileSaver.call);

        await expectLater(
          service.loginFfn(email: 'me@example.com', password: 'bad'),
          throwsA(isA<AuthFailedError>()),
        );
        expect(fakeSettings.ffnSession, isNull);
        expect(fakeSettings.ffnCredentials, isNull);
      });

      test('fetchFicMetadata forwards the FFN session token, not the AO3 one', () async {
        final fakeSettings = _FakeSettings()
          ..session = 'ao3-token'
          ..ffnSession = 'ffn-token';
        final fakeClient = FakeFicfetchClient(ffnResult);
        final service = MetadataService(fakeSettings, fakeClient, fileSaver.call);

        await service.fetchFicMetadata(ffnUri);

        expect(fakeClient.lastFfnSessionToken, 'ffn-token');
        expect(fakeClient.lastSessionToken, isNull);
      });

      test('fetchFicMetadata renews an expired FFN token and retries', () async {
        final fakeSettings = _FakeSettings()
          ..ffnSession = 'stale'
          ..ffnCredentials = (email: 'me@example.com', password: 'pw');
        final fakeClient = FakeFicfetchClient(ffnResult)
          ..nextFetchError = const AuthRequiredError('expired');
        final service = MetadataService(fakeSettings, fakeClient, fileSaver.call);

        await service.fetchFicMetadata(ffnUri);

        expect(fakeClient.fetchCalls, 2);
        expect(fakeClient.ffnLoginCalls, 1);
        expect(fakeSettings.ffnSession, 'ffn-token-me@example.com');
        expect(fakeClient.lastFfnSessionToken, 'ffn-token-me@example.com');
      });

      test(
        'falls back to scraping and keeps the login when renewal hits a network error',
        () async {
          final fakeSettings = _FakeSettings()
            ..ffnSession = 'stale'
            ..ffnCredentials = (email: 'me@example.com', password: 'pw');
          final fakeClient = FakeFicfetchClient(ffnResult)
            ..nextFetchError = const AuthRequiredError('expired')
            ..ffnLoginError = const FetchError('offline');
          final service = MetadataService(fakeSettings, fakeClient, fileSaver.call);

          final meta = await service.fetchFicMetadata(ffnUri);

          expect(meta.title, 'App Story');
          expect(fakeClient.fetchCalls, 2);
          expect(fakeClient.lastFfnSessionToken, isNull);
          expect(fakeSettings.ffnCredentials, isNotNull);
        },
      );

      test('clears the FFN login when the stored password is rejected', () async {
        final fakeSettings = _FakeSettings()
          ..ffnSession = 'stale'
          ..ffnCredentials = (email: 'me@example.com', password: 'old-pw');
        final fakeClient = FakeFicfetchClient(ffnResult)
          ..nextFetchError = const AuthRequiredError('expired')
          ..ffnLoginError = const AuthFailedError('Login failed: Login error');
        final service = MetadataService(fakeSettings, fakeClient, fileSaver.call);

        final meta = await service.fetchFicMetadata(ffnUri);

        expect(meta.title, 'App Story');
        expect(fakeClient.lastFfnSessionToken, isNull);
        expect(fakeSettings.ffnSession, isNull);
        expect(fakeSettings.ffnCredentials, isNull);
      });

      test('downloadFic forwards the FFN session token', () async {
        final fakeSettings = _FakeSettings()..ffnSession = 'ffn-token';
        final fakeClient = FakeFicfetchClient();
        final service = MetadataService(fakeSettings, fakeClient, fileSaver.call);

        await service.downloadFic(ffnUri);

        expect(fakeClient.lastFfnSessionToken, 'ffn-token');
      });
    });
  });
}
