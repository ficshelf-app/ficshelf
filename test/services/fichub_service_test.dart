import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ficshelf/services/metadata_service.dart';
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

class RecordingFileSaver implements FicFileSaver {
  String? lastName;
  Uint8List? lastBytes;
  String? result;

  @override
  Future<String?> save({
    required String name,
    required Uint8List bytes,
    required String fileExtension,
  }) async {
    lastName = '$name.$fileExtension';
    lastBytes = bytes;
    return result;
  }
}

void main() {
  late RecordingFileSaver fileSaver;

  setUp(() {
    fileSaver = RecordingFileSaver();
  });

  group('FicHubService', () {
    test('fetchFicMetadata maps meta payloads', () async {
      final service = MetadataService(
        dio: FakeDio((path, {queryParameters, options}) async {
          return Response(
            requestOptions: RequestOptions(path: path),
            data: {
              'title': 'Example Fic',
              'author': 'Author',
              'source': 'https://archiveofourown.org/works/1',
              'words': 1234,
              'created': '2024-01-01T00:00:00.000',
              'updated': '2024-01-02T00:00:00.000',
              'rawExtendedMeta': {
                'fandom': ['Fandom'],
                'character': ['Hero'],
              },
            },
          );
        }),
        fileSaver: fileSaver,
      );

      final meta = await service.fetchFicMetadata(.parse('https://archiveofourown.org/works/1'));

      expect(meta.title, 'Example Fic');
      expect(meta.author, 'Author');
      expect(meta.tags, containsAll(['Fandom', 'Hero']));
    });

    test('downloadFic returns a sanitized downloaded fic without saving it', () async {
      final service = MetadataService(
        dio: FakeDio((path, {queryParameters, options}) async {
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
        fileSaver: fileSaver,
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
      final service = MetadataService(fileSaver: fileSaver);
      fileSaver.result = '/tmp/downloaded.epub';

      final path = await service.saveDownloadedFic(
        DownloadedFic(bytes: Uint8List.fromList([1, 2, 3, 4]), fileName: 'Bad Title - Author.epub'),
      );

      expect(path, '/tmp/downloaded.epub');
      expect(fileSaver.lastName, 'Bad Title - Author.epub');
      expect(fileSaver.lastBytes, Uint8List.fromList([1, 2, 3, 4]));
    });

    test('saveDownloadedFic returns null when saving is cancelled', () async {
      final service = MetadataService(fileSaver: fileSaver);

      final path = await service.saveDownloadedFic(
        DownloadedFic(bytes: Uint8List.fromList([9, 8, 7]), fileName: 'Title - Author.epub'),
      );

      expect(path, isNull);
      expect(fileSaver.lastName, 'Title - Author.epub');
      expect(fileSaver.lastBytes, Uint8List.fromList([9, 8, 7]));
    });

    test('saveDownloadedFic preserves an empty save result when saving is cancelled', () async {
      final service = MetadataService(fileSaver: fileSaver);
      fileSaver.result = '';

      final path = await service.saveDownloadedFic(
        DownloadedFic(bytes: Uint8List.fromList([9, 8, 7]), fileName: 'Title - Author.epub'),
      );

      expect(path, '');
    });
  });
}
