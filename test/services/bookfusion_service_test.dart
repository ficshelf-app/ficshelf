import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ficshelf/models/fic_status.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:ficshelf/services/bookfusion_service.dart';
import 'package:ficshelf/services/metadata_service.dart';
import 'package:ficshelf/utils/settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/test_harness.dart';

class RecordingDioAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  final Map<String, Object?> bodies = {};
  bool existingUpload = false;
  int missingUploadStatus = 404;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (requestStream != null) {
      bodies['${options.method} ${options.uri}'] = await requestStream.fold<List<int>>(
        [],
        (bytes, chunk) => bytes..addAll(chunk),
      );
    }

    if (options.path.endsWith('/uploads/init')) {
      return _json(200, {
        'url': 'https://storage.example/upload',
        'params': {'key': 'uploads/123/book.epub', 'policy': 'policy'},
      });
    }
    if (options.path == 'https://storage.example/upload') {
      return ResponseBody.fromString('', 204);
    }
    if (options.path.endsWith('/uploads/finalize')) {
      return _json(200, {'id': 123});
    }
    if (options.path.endsWith('/uploads/123')) {
      return _json(200, {'id': 123});
    }
    if (options.method == 'GET' && options.path.contains('/uploads/')) {
      return existingUpload
          ? _json(200, {'id': 123})
          : _json(missingUploadStatus, {'message': 'not found'});
    }
    if (options.method == 'PUT' && options.path.endsWith('/uploads/123')) {
      return _json(200, {'id': 123});
    }

    return _json(500, {'message': 'unexpected ${options.method} ${options.path}'});
  }

  ResponseBody _json(int statusCode, Object data) {
    return ResponseBody.fromString(
      jsonEncode(data),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('BookFusionService', () {
    test('calculates BookFusion digest from size, null byte, and file bytes', () {
      expect(
        calculateBookFusionDigest(Uint8List.fromList([1, 2, 3, 4])),
        '3e2c2cc4a9ccea98d34b83c32ce9885d260d7beff90c6367f9e04757256ee02c',
      );
    });

    test('uploads a missing fic through init, storage upload, and finalize', () async {
      final settings = Settings(
        localAuth: TestLocalAuthentication(false),
        secureStore: TestSecureSettingsStore(),
      );
      await settings.initialize();
      await settings.saveBookFusionApiKey('bookfusion-key');
      final adapter = RecordingDioAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      final service = BookFusionService(dio: dio, settings: settings);

      final result = await service.uploadFic(
        DownloadedFic(bytes: Uint8List.fromList([1, 2, 3]), fileName: 'Fic.epub'),
        createTestFic(
          title: 'Fic',
          author: 'Author',
          description: 'Summary',
          tags: '["tag-one","tag-two"]',
        ),
        coverBytes: Uint8List.fromList([9, 9]),
      );

      expect(result.alreadyExisted, false);
      expect(result.coverUploaded, true);
      expect(adapter.requests.map((request) => request.method), ['GET', 'POST', 'POST', 'POST']);
      expect(adapter.requests.last.path.endsWith('/uploads/finalize'), true);
      final finalizeBody = utf8.decode(
        adapter.bodies.entries.firstWhere((entry) => entry.key.contains('/uploads/finalize')).value
            as List<int>,
      );
      expect(finalizeBody, contains('metadata[title]'));
      expect(finalizeBody, contains('metadata[author_list][]'));
      expect(finalizeBody, contains('metadata[cover]'));
    });

    test('continues upload when duplicate check returns server error', () async {
      final settings = Settings(
        localAuth: TestLocalAuthentication(false),
        secureStore: TestSecureSettingsStore(),
      );
      await settings.initialize();
      await settings.saveBookFusionApiKey('bookfusion-key');
      final adapter = RecordingDioAdapter()..missingUploadStatus = 500;
      final dio = Dio()..httpClientAdapter = adapter;
      final service = BookFusionService(dio: dio, settings: settings);

      final result = await service.uploadFic(
        DownloadedFic(bytes: Uint8List.fromList([1, 2, 3]), fileName: 'Fic.epub'),
        createTestFic(title: 'Fic', author: 'Author'),
      );

      expect(result.alreadyExisted, false);
      expect(adapter.requests.map((request) => request.method), ['GET', 'POST', 'POST', 'POST']);
    });

    test('updates metadata when upload already exists by digest', () async {
      final settings = Settings(
        localAuth: TestLocalAuthentication(false),
        secureStore: TestSecureSettingsStore(),
      );
      await settings.initialize();
      await settings.saveBookFusionApiKey('bookfusion-key');
      final adapter = RecordingDioAdapter()..existingUpload = true;
      final dio = Dio()..httpClientAdapter = adapter;
      final service = BookFusionService(dio: dio, settings: settings);

      final result = await service.uploadFic(
        DownloadedFic(bytes: Uint8List.fromList([1, 2, 3]), fileName: 'Fic.epub'),
        createTestFic(),
      );

      expect(result.alreadyExisted, true);
      expect(adapter.requests.map((request) => request.method), ['GET', 'PUT']);
      expect(adapter.requests.last.path.endsWith('/uploads/123'), true);
    });

    test('throws when API key is missing', () async {
      final settings = Settings(
        localAuth: TestLocalAuthentication(false),
        secureStore: TestSecureSettingsStore(),
      );
      await settings.initialize();
      final service = BookFusionService(settings: settings);

      await expectLater(
        service.uploadFic(
          DownloadedFic(bytes: Uint8List.fromList([1]), fileName: 'Fic.epub'),
          createTestFic(status: FicStatus.complete, readStatus: ReadStatus.unread),
        ),
        throwsStateError,
      );
    });
  });
}
