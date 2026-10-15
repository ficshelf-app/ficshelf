import 'dart:convert';
import 'dart:typed_data';

import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/core/utils/downloads.dart';
import 'package:ficshelf/services/metadata_service.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mockito/mockito.dart';

/// A [FicfetchClient] that returns a fixed [FicMetadata] response.
class FakeFicfetchClient extends FicfetchClient {
  final FicMetadata? _nextResult;
  String? lastUrl;
  String? lastSessionToken;
  int loginCalls = 0;
  Ao3AuthSession? loginResult;
  Object? nextFetchError;
  int fetchCalls = 0;
  Object? nextDownloadError;
  int downloadCalls = 0;
  FicEpub? nextEpubResult;

  FakeFicfetchClient([this._nextResult]) : super(MockClient((_) async => http.Response('', 500)));

  @override
  Future<FicMetadata> fetchMetadata(
    String url, {
    String? ao3SessionToken,
    Map<String, String>? headers,
    String? fichubUserAgent,
  }) async {
    fetchCalls++;
    lastUrl = url;
    lastSessionToken = ao3SessionToken;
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
    Map<String, String>? headers,
    String? fichubUserAgent,
    Duration chapterDelay = const Duration(seconds: 1),
    Uint8List? coverImage,
  }) async {
    downloadCalls++;
    lastUrl = url;
    lastSessionToken = ao3SessionToken;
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
  Future<String?> readAo3Session() async => null;

  @override
  Future<({String username, String password})?> readAo3Credentials() async => null;
}

class _StaticSessionSettings extends Mock implements Settings {
  final String value;
  _StaticSessionSettings(this.value);

  @override
  Future<String?> readAo3Session() async => value;

  @override
  Future<({String username, String password})?> readAo3Credentials() async => null;
}

class _FakeSettings extends Mock implements Settings {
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
      final fakeResult = const FicMetadata(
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
      final fakeResult = const FicMetadata(
        title: 'Restricted',
        author: 'Author',
        source: 'https://archiveofourown.org/works/42',
        wordCount: 1,
        chapterCount: 1,
        status: 'Ongoing',
        tags: [],
        description: null,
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

    test('fetchFicMetadata passes null session when no AO3 session', () async {
      final fakeResult = const FicMetadata(
        title: 'Open',
        author: 'Author',
        source: 'https://archiveofourown.org/works/7',
        wordCount: 1,
        chapterCount: 1,
        status: 'Ongoing',
        tags: [],
        description: null,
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

        final fakeResult = const FicMetadata(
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

      final fakeResult = const FicMetadata(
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
  });
}
