import 'dart:convert';
import 'dart:typed_data';

import 'package:ficshelf/core/network/dto/fic_status.dart';
import 'package:ficshelf/core/network/dto/read_status.dart';
import 'package:ficshelf/core/utils/downloads.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/services/bookfusion_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/test_harness.dart';

class RecordingHttpClient extends http.BaseClient {
  final List<http.BaseRequest> requests = [];
  final Map<String, List<int>> bodies = {};
  bool existingUpload = false;
  int missingUploadStatus = 404;
  int initStatus = 200;
  int finalizeStatus = 200;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    final path = request.url.toString();
    final key = '${request.method} $path';

    final bytes = await request.finalize().toBytes();
    bodies[key] = bytes;

    if (path.endsWith('/uploads/init')) {
      return _json(initStatus, {
        'url': 'https://storage.example/upload',
        'params': {'key': 'uploads/123/book.epub', 'policy': 'policy'},
      }, request);
    }
    if (path == 'https://storage.example/upload') {
      return http.StreamedResponse(const Stream.empty(), 204, request: request);
    }
    if (path.endsWith('/uploads/finalize') || path.endsWith('/uploads/123')) {
      return _json(finalizeStatus, {'id': 123}, request);
    }
    if (request.method == 'GET' && path.contains('/uploads/')) {
      return existingUpload
          ? _json(200, {'id': 123}, request)
          : _json(missingUploadStatus, {'message': 'not found'}, request);
    }
    if (request.method == 'PUT' && path.endsWith('/uploads/123')) {
      return _json(200, {'id': 123}, request);
    }

    return _json(500, {'message': 'unexpected ${request.method} $path'}, request);
  }

  http.StreamedResponse _json(int statusCode, Object data, http.BaseRequest request) {
    final bytes = utf8.encode(jsonEncode(data));
    return http.StreamedResponse(
      Stream.value(bytes),
      statusCode,
      headers: {'content-type': 'application/json'},
      contentLength: bytes.length,
      request: request,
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
      final client = RecordingHttpClient();
      final service = BookFusionService(client, settings);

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
      expect(client.requests.map((request) => request.method), ['GET', 'POST', 'POST', 'POST']);
      expect(client.requests.last.url.path.endsWith('/uploads/finalize'), true);
      final finalizeBody = utf8.decode(
        client.bodies.entries.firstWhere((entry) => entry.key.contains('/uploads/finalize')).value,
      );
      expect(finalizeBody, contains('metadata[title]'));
      expect(finalizeBody, contains('metadata[author_list][]'));
      expect(finalizeBody, contains('metadata[cover]'));
    });

    test('uploads a missing fic when init and finalize return 201 Created', () async {
      final settings = Settings(
        localAuth: TestLocalAuthentication(false),
        secureStore: TestSecureSettingsStore(),
      );
      await settings.initialize();
      await settings.saveBookFusionApiKey('bookfusion-key');
      final client = RecordingHttpClient()
        ..initStatus = 201
        ..finalizeStatus = 201;
      final service = BookFusionService(client, settings);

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
      expect(client.requests.map((request) => request.method), ['GET', 'POST', 'POST', 'POST']);
    });

    test('continues upload when duplicate check returns server error', () async {
      final settings = Settings(
        localAuth: TestLocalAuthentication(false),
        secureStore: TestSecureSettingsStore(),
      );
      await settings.initialize();
      await settings.saveBookFusionApiKey('bookfusion-key');
      final client = RecordingHttpClient()..missingUploadStatus = 500;
      final service = BookFusionService(client, settings);

      final result = await service.uploadFic(
        DownloadedFic(bytes: Uint8List.fromList([1, 2, 3]), fileName: 'Fic.epub'),
        createTestFic(title: 'Fic', author: 'Author'),
      );

      expect(result.alreadyExisted, false);
      expect(client.requests.map((request) => request.method), ['GET', 'POST', 'POST', 'POST']);
    });

    test('updates metadata when upload already exists by digest', () async {
      final settings = Settings(
        localAuth: TestLocalAuthentication(false),
        secureStore: TestSecureSettingsStore(),
      );
      await settings.initialize();
      await settings.saveBookFusionApiKey('bookfusion-key');
      final client = RecordingHttpClient()..existingUpload = true;
      final service = BookFusionService(client, settings);

      final result = await service.uploadFic(
        DownloadedFic(bytes: Uint8List.fromList([1, 2, 3]), fileName: 'Fic.epub'),
        createTestFic(),
      );

      expect(result.alreadyExisted, true);
      expect(client.requests.map((request) => request.method), ['GET', 'PUT']);
      expect(client.requests.last.url.path.endsWith('/uploads/123'), true);
    });

    test('reports progress stages and sets accurate contentLength on multipart requests', () async {
      final settings = Settings(
        localAuth: TestLocalAuthentication(false),
        secureStore: TestSecureSettingsStore(),
      );
      await settings.initialize();
      await settings.saveBookFusionApiKey('bookfusion-key');
      final client = RecordingHttpClient();
      final service = BookFusionService(client, settings);
      final stages = <String>[];

      final result = await service.uploadFic(
        DownloadedFic(bytes: Uint8List.fromList([1, 2, 3]), fileName: 'Fic.epub'),
        createTestFic(title: 'Fic', author: 'Author'),
        coverBytes: Uint8List.fromList([4, 5, 6]),
        onProgress: stages.add,
      );

      expect(result.alreadyExisted, false);
      expect(stages, [
        'Checking BookFusion library...',
        'Preparing upload...',
        'Uploading book file...',
        'Processing on BookFusion...',
      ]);

      for (final request in client.requests.where((r) => r.method == 'POST')) {
        expect(request.contentLength, isNotNull);
        final recordedBytes = client.bodies['${request.method} ${request.url}']!;
        expect(request.contentLength, recordedBytes.length);
      }
    });

    test('throws when API key is missing', () async {
      final settings = Settings(
        localAuth: TestLocalAuthentication(false),
        secureStore: TestSecureSettingsStore(),
      );
      await settings.initialize();
      final service = BookFusionService(MockClient((_) async => http.Response('', 500)), settings);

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
