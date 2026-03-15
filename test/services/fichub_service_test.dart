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
              'meta': {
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

    test('downloadFic saves sanitized file names and returns a downloaded fic', () async {
      final service = MetadataService(
        dio: FakeDio((path, {queryParameters, options}) async {
          if (path.contains('/api/v0/epub')) {
            return Response(
              requestOptions: RequestOptions(path: path),
              data: {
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
      fileSaver.result = '/tmp/downloaded.epub';

      final downloaded = await service.downloadFic(.parse('https://archiveofourown.org/works/2'));

      expect(downloaded, isNotNull);
      expect(downloaded!.path, '/tmp/downloaded.epub');
      expect(downloaded.fileName.endsWith('.epub'), true);
      expect(fileSaver.lastName?.contains('/'), false);
      expect(fileSaver.lastName?.contains(':'), false);
      expect(fileSaver.lastBytes, Uint8List.fromList([1, 2, 3, 4]));
    });

    test('downloadFic returns null when saving is cancelled', () async {
      final service = MetadataService(
        dio: FakeDio((path, {queryParameters, options}) async {
          if (path.contains('/api/v0/epub')) {
            return Response(
              requestOptions: RequestOptions(path: path),
              data: {
                'epub_url': '/download/456.epub',
                'meta': {'title': 'Title', 'author': 'Author'},
              },
            );
          }

          return Response(
            requestOptions: RequestOptions(path: path),
            data: [9, 8, 7],
          );
        }),
        fileSaver: fileSaver,
      );
      fileSaver.result = '';

      final downloaded = await service.downloadFic(.parse('https://archiveofourown.org/works/3'));

      expect(downloaded, isNull);
    });
  });
}
