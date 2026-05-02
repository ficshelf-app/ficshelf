import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/services/metadata_service.dart';
import 'package:ficshelf/utils/settings.dart';
import 'package:injectable/injectable.dart';

String calculateBookFusionDigest(Uint8List bytes) {
  return sha256.convert([...utf8.encode(bytes.length.toString()), 0, ...bytes]).toString();
}

class BookFusionUploadResult {
  final bool alreadyExisted;
  final bool coverUploaded;

  const BookFusionUploadResult({required this.alreadyExisted, required this.coverUploaded});
}

@singleton
class BookFusionService {
  static const _baseUrl = 'https://www.bookfusion.com/calibre-api/v1';

  final Dio _dio;
  final Settings _settings;

  BookFusionService({Dio? dio, required Settings settings})
    : _dio = dio ?? Dio(),
      _settings = settings;

  @factoryMethod
  static BookFusionService create(Settings settings) => BookFusionService(settings: settings);

  Future<BookFusionUploadResult> uploadFic(
    DownloadedFic download,
    Fic fic, {
    Uint8List? coverBytes,
  }) async {
    final apiKey = await _settings.readBookFusionApiKey();
    if (apiKey == null || apiKey.trim().isEmpty) {
      throw StateError('BookFusion API key is not configured.');
    }

    final digest = calculateBookFusionDigest(download.bytes);
    final authOptions = _authenticatedOptions(apiKey);
    final existingUpload = await _findExistingUpload(digest, authOptions);

    if (existingUpload == null) {
      final initResponse = await _dio.post(
        '$_baseUrl/uploads/init',
        data: FormData.fromMap({'filename': download.fileName, 'digest': digest}),
        options: authOptions,
      );
      final initData = _asMap(initResponse.data);
      final uploadUrl = initData['url']?.toString();
      final params = _asMap(initData['params']);
      final key = params['key']?.toString();

      if (uploadUrl == null || uploadUrl.isEmpty || key == null || key.isEmpty) {
        throw const FormatException('BookFusion upload initialization returned invalid data.');
      }

      await _uploadFileToStorage(uploadUrl, params, download);
      await _dio.post(
        '$_baseUrl/uploads/finalize',
        data: _buildMetadataFormData(fic, key: key, digest: digest, coverBytes: coverBytes),
        options: authOptions,
      );

      return BookFusionUploadResult(
        alreadyExisted: false,
        coverUploaded: coverBytes != null && coverBytes.isNotEmpty,
      );
    }

    final id = existingUpload['id']?.toString();
    if (id == null || id.isEmpty) {
      throw const FormatException('BookFusion existing upload did not include an id.');
    }

    await _dio.put(
      '$_baseUrl/uploads/$id',
      data: _buildMetadataFormData(fic, coverBytes: coverBytes),
      options: authOptions,
    );

    return BookFusionUploadResult(
      alreadyExisted: true,
      coverUploaded: coverBytes != null && coverBytes.isNotEmpty,
    );
  }

  Future<Map<String, dynamic>?> _findExistingUpload(String digest, Options options) async {
    try {
      final response = await _dio.get('$_baseUrl/uploads/$digest', options: options);
      return _asMap(response.data);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      if (e.response?.statusCode == 500) return null;
      rethrow;
    }
  }

  Future<void> _uploadFileToStorage(
    String uploadUrl,
    Map<String, dynamic> params,
    DownloadedFic download,
  ) async {
    final formData = FormData();
    for (final entry in params.entries) {
      formData.fields.add(MapEntry(entry.key, entry.value.toString()));
    }
    formData.files.add(
      MapEntry(
        'file',
        MultipartFile.fromBytes(
          download.bytes,
          filename: download.fileName,
          contentType: DioMediaType.parse('application/epub+zip'),
        ),
      ),
    );

    await _dio.post(uploadUrl, data: formData);
  }

  FormData _buildMetadataFormData(Fic fic, {String? key, String? digest, Uint8List? coverBytes}) {
    final formData = FormData();
    if (key != null) formData.fields.add(MapEntry('key', key));
    if (digest != null) formData.fields.add(MapEntry('digest', digest));
    formData.fields.addAll([
      MapEntry('metadata[title]', fic.title),
      MapEntry('metadata[summary]', fic.description ?? ''),
      MapEntry('metadata[author_list][]', fic.author),
    ]);

    for (final tag in _decodeTags(fic.tags)) {
      formData.fields.add(MapEntry('metadata[tag_list][]', tag));
    }

    if (coverBytes != null && coverBytes.isNotEmpty) {
      formData.files.add(
        MapEntry(
          'metadata[cover]',
          MultipartFile.fromBytes(
            coverBytes,
            filename: 'cover.png',
            contentType: DioMediaType.parse('image/png'),
          ),
        ),
      );
    }

    return formData;
  }

  Options _authenticatedOptions(String apiKey) {
    final credentials = base64Encode(utf8.encode('$apiKey:'));
    return Options(headers: {'Authorization': 'Basic $credentials'});
  }

  Map<String, dynamic> _asMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return value.map((key, value) => MapEntry(key.toString(), value));
    throw const FormatException('Expected a JSON object.');
  }

  List<String> _decodeTags(String tags) {
    final decoded = jsonDecode(tags);
    if (decoded is! List) return const [];
    return decoded.whereType<String>().toList(growable: false);
  }
}
