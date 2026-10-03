import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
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

import '../support/dio_stubs.dart';

/// A [FicfetchClient] that returns a fixed [FicMetadata] response.
class FakeFicfetchClient extends FicfetchClient {
  final FicMetadata? _nextResult;
  String? lastUrl;
  String? lastSessionToken;

  FakeFicfetchClient([this._nextResult]) : super(MockClient((_) async => http.Response('', 500)));

  @override
  Future<FicMetadata> fetchMetadata(
    String url, {
    String? ao3SessionToken,
    Map<String, String>? headers,
    String? fichubUserAgent,
  }) async {
    lastUrl = url;
    lastSessionToken = ao3SessionToken;
    return _nextResult!;
  }
}

class DownloadDioAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.uri.path.contains('/api/v0/epub')) {
      return ResponseBody.fromString(
        jsonEncode({
          'err': 0,
          'epub_url': '/download/123.epub',
          'meta': {'title': 'Bad/Title', 'author': 'Bad:Author'},
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    return ResponseBody.fromBytes(Uint8List.fromList([1, 2, 3, 4]), 200);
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
}

class _StaticSessionSettings extends Mock implements Settings {
  final String value;
  _StaticSessionSettings(this.value);

  @override
  Future<String?> readAo3Session() async => value;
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
      final service = MetadataService(
        _NoSessionSettings(),
        fakeClient,
        Dio()..httpClientAdapter = FailingDioAdapter(),
        fileSaver.call,
      );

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
        Dio()..httpClientAdapter = FailingDioAdapter(),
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
      final service = MetadataService(
        _NoSessionSettings(),
        fakeClient,
        Dio()..httpClientAdapter = FailingDioAdapter(),
        fileSaver.call,
      );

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
        return http.Response([1, 2, 3, 4].toString(), 200);
      });

      final service = MetadataService(
        getIt<Settings>(),
        FicfetchClient(mockHttp),
        Dio()..httpClientAdapter = DownloadDioAdapter(),
        fileSaver.call,
      );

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
        Dio()..httpClientAdapter = FailingDioAdapter(),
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
        Dio()..httpClientAdapter = FailingDioAdapter(),
        fileSaver.call,
      );

      final path = await service.saveDownloadedFic(
        DownloadedFic(bytes: Uint8List.fromList([9, 8, 7]), fileName: 'Title - Author.epub'),
      );

      expect(path, isNull);
      expect(fileSaver.lastName, 'Title - Author.epub');
      expect(fileSaver.lastBytes, Uint8List.fromList([9, 8, 7]));
    });

    test('saveDownloadedFic preserves an empty save result when saving is cancelled', () async {
      final dummyClient = MockClient((_) async => http.Response('', 500));
      final service = MetadataService(
        getIt<Settings>(),
        FicfetchClient(dummyClient),
        Dio()..httpClientAdapter = FailingDioAdapter(),
        fileSaver.call,
      );
      fileSaver.result = '';

      final path = await service.saveDownloadedFic(
        DownloadedFic(bytes: Uint8List.fromList([9, 8, 7]), fileName: 'Title - Author.epub'),
      );

      expect(path, '');
    });
  });
}
