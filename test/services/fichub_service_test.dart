import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/metadata_service.dart';
import 'package:ficshelf/utils/settings.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';

class FakeDio extends Mock implements Dio {
  FakeDio(this.handler);

  final Future<Response<dynamic>> Function(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  })
  handler;

  @override
  BaseOptions get options => BaseOptions();

  @override
  Interceptors get interceptors => Interceptors();

  @override
  Future<Response<T>> get<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    final response = await handler(path, queryParameters: queryParameters, options: options);
    return Response<T>(
      requestOptions: response.requestOptions,
      data: response.data as T,
      statusCode: response.statusCode,
    );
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

  group('FicHubService', () {
    test('fetchFicMetadata maps FicFetch payloads', () async {
      final settings = _NoSessionSettings();
      final service = MetadataService(
        settings,
        FakeDio((path, {queryParameters, options}) async {
          expect(path, 'http://localhost:8000/metadata');
          expect(queryParameters, {'url': 'https://archiveofourown.org/works/1'});
          return Response(
            requestOptions: RequestOptions(path: path),
            data: {
              'title': 'Example Fic',
              'author': 'Author',
              'url': 'https://archiveofourown.org/works/1',
              'word_count': 1234,
              'chapter_count': 12,
              'created_date': '2024-01-01',
              'updated_date': '2024-01-02',
              'status': 'Completed',
              'tags': ['Fandom', 'Hero'],
              'description': 'Summary',
            },
          );
        }),
        fileSaver.call,
      );

      final meta = await service.fetchFicMetadata(.parse('https://archiveofourown.org/works/1'));

      expect(meta.title, 'Example Fic');
      expect(meta.author, 'Author');
      expect(meta.tags, containsAll(['Fandom', 'Hero']));
      expect(meta.source, 'https://archiveofourown.org/works/1');
      expect(meta.words, 1234);
    });

    test('fetchFicMetadata forwards AO3 session as X-AO3-Session header', () async {
      String? capturedHeader;
      final settings = _StaticSessionSettings('my-session');
      final service = MetadataService(
        settings,
        FakeDio((path, {queryParameters, options}) async {
          capturedHeader = options?.headers?['X-AO3-Session'];
          return Response(
            requestOptions: RequestOptions(path: path),
            data: {
              'title': 'Restricted',
              'author': 'Author',
              'url': 'https://archiveofourown.org/works/42',
              'word_count': 1,
              'chapter_count': 1,
              'created_date': null,
              'updated_date': null,
              'status': null,
              'tags': [],
              'description': null,
            },
          );
        }),
        fileSaver.call,
      );

      await service.fetchFicMetadata(.parse('https://archiveofourown.org/works/42'));

      expect(capturedHeader, 'my-session');
    });

    test('fetchFicMetadata omits X-AO3-Session header when no session', () async {
      bool? headerPresent;
      final settings = _NoSessionSettings();
      final service = MetadataService(
        settings,
        FakeDio((path, {queryParameters, options}) async {
          headerPresent = options?.headers?.containsKey('X-AO3-Session') ?? false;
          return Response(
            requestOptions: RequestOptions(path: path),
            data: {
              'title': 'Open',
              'author': 'Author',
              'url': 'https://archiveofourown.org/works/7',
              'word_count': 1,
              'chapter_count': 1,
              'created_date': null,
              'updated_date': null,
              'status': null,
              'tags': [],
              'description': null,
            },
          );
        }),
        fileSaver.call,
      );

      await service.fetchFicMetadata(.parse('https://archiveofourown.org/works/7'));

      expect(headerPresent, false);
    });

    test('downloadFic returns a sanitized downloaded fic without saving it', () async {
      final service = MetadataService(
        getIt<Settings>(),
        FakeDio((path, {queryParameters, options}) async {
          if (path.contains('/api/v0/epub')) {
            return Response(
              requestOptions: RequestOptions(path: path),
              data: {
                'err': 0,
                'epub_url': '/download/123.epub',
                'meta': {'title': 'Bad/Title', 'author': 'Bad:Author'},
              },
            );
          }

          return Response(
            requestOptions: RequestOptions(path: path),
            data: [1, 2, 3, 4],
          );
        }),
        fileSaver.call,
      );

      final downloaded = await service.downloadFic(.parse('https://archiveofourown.org/works/2'));

      expect(downloaded.fileName.endsWith('.epub'), true);
      expect(downloaded.fileName.contains('/'), false);
      expect(downloaded.fileName.contains(':'), false);
      expect(downloaded.bytes, Uint8List.fromList([1, 2, 3, 4]));
      expect(fileSaver.lastName, isNull);
      expect(fileSaver.lastBytes, isNull);
    });

    test('saveDownloadedFic writes the downloaded fic with the expected file name', () async {
      final service = MetadataService(getIt<Settings>(), Dio(), fileSaver.call);
      fileSaver.result = '/tmp/downloaded.epub';

      final path = await service.saveDownloadedFic(
        DownloadedFic(bytes: .fromList([1, 2, 3, 4]), fileName: 'Bad Title - Author.epub'),
      );

      expect(path, '/tmp/downloaded.epub');
      expect(fileSaver.lastName, 'Bad Title - Author.epub');
      expect(fileSaver.lastBytes, Uint8List.fromList([1, 2, 3, 4]));
    });

    test('saveDownloadedFic returns null when saving is cancelled', () async {
      final service = MetadataService(getIt<Settings>(), Dio(), fileSaver.call);

      final path = await service.saveDownloadedFic(
        DownloadedFic(bytes: .fromList([9, 8, 7]), fileName: 'Title - Author.epub'),
      );

      expect(path, isNull);
      expect(fileSaver.lastName, 'Title - Author.epub');
      expect(fileSaver.lastBytes, Uint8List.fromList([9, 8, 7]));
    });

    test('saveDownloadedFic preserves an empty save result when saving is cancelled', () async {
      final service = MetadataService(getIt<Settings>(), Dio(), fileSaver.call);
      fileSaver.result = '';

      final path = await service.saveDownloadedFic(
        DownloadedFic(bytes: .fromList([9, 8, 7]), fileName: 'Title - Author.epub'),
      );

      expect(path, '');
    });
  });
}
