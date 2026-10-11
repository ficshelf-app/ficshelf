import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/downloads.dart';
import 'package:ficshelf/core/utils/settings.dart';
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

  final http.Client _client;
  final Settings _settings;

  BookFusionService(http.Client client, Settings settings) : _client = client, _settings = settings;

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
    final headers = _authHeaders(apiKey);
    final existingUpload = await _findExistingUpload(digest, headers);

    if (existingUpload == null) {
      final initRequest = _MultipartFormDataRequest('POST', Uri.parse('$_baseUrl/uploads/init'))
        ..headers.addAll(headers)
        ..fields.addAll([MapEntry('filename', download.fileName), MapEntry('digest', digest)]);

      final initStreamed = await _client.send(initRequest);
      final initResponse = await http.Response.fromStream(initStreamed);
      if (initResponse.statusCode != 200) {
        throw HttpException(
          'BookFusion upload initialization failed (${initResponse.statusCode}).',
        );
      }

      final initData = jsonDecode(initResponse.body) as Map<String, dynamic>;
      final uploadUrl = initData['url']?.toString();
      final params = initData['params'] as Map<String, dynamic>?;
      final key = params?['key']?.toString();

      if (uploadUrl == null || uploadUrl.isEmpty || key == null || key.isEmpty) {
        throw const FormatException('BookFusion upload initialization returned invalid data.');
      }

      await _uploadFileToStorage(uploadUrl, params!, download);

      final finalizeRequest = _buildMetadataRequest(
        'POST',
        Uri.parse('$_baseUrl/uploads/finalize'),
        fic,
        key: key,
        digest: digest,
        coverBytes: coverBytes,
      )..headers.addAll(headers);

      final finalizeStreamed = await _client.send(finalizeRequest);
      final finalizeResponse = await http.Response.fromStream(finalizeStreamed);
      if (finalizeResponse.statusCode != 200) {
        throw HttpException(
          'BookFusion upload finalization failed (${finalizeResponse.statusCode}).',
        );
      }

      return BookFusionUploadResult(
        alreadyExisted: false,
        coverUploaded: coverBytes != null && coverBytes.isNotEmpty,
      );
    }

    final id = existingUpload['id']?.toString();
    if (id == null || id.isEmpty) {
      throw const FormatException('BookFusion existing upload did not include an id.');
    }

    final updateRequest = _buildMetadataRequest(
      'PUT',
      Uri.parse('$_baseUrl/uploads/$id'),
      fic,
      coverBytes: coverBytes,
    )..headers.addAll(headers);

    final updateStreamed = await _client.send(updateRequest);
    final updateResponse = await http.Response.fromStream(updateStreamed);
    if (updateResponse.statusCode != 200) {
      throw HttpException(
        'BookFusion existing upload update failed (${updateResponse.statusCode}).',
      );
    }

    return BookFusionUploadResult(
      alreadyExisted: true,
      coverUploaded: coverBytes != null && coverBytes.isNotEmpty,
    );
  }

  Future<Map<String, dynamic>?> _findExistingUpload(
    String digest,
    Map<String, String> headers,
  ) async {
    final response = await _client.get(Uri.parse('$_baseUrl/uploads/$digest'), headers: headers);
    if (response.statusCode == 404 || response.statusCode == 500) {
      return null;
    }
    if (response.statusCode != 200) {
      throw HttpException('Failed to check existing upload (${response.statusCode}).');
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<void> _uploadFileToStorage(
    String uploadUrl,
    Map<String, dynamic> params,
    DownloadedFic download,
  ) async {
    final request = _MultipartFormDataRequest('POST', Uri.parse(uploadUrl));
    for (final entry in params.entries) {
      request.fields.add(MapEntry(entry.key, entry.value.toString()));
    }
    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        download.bytes,
        filename: download.fileName,
        contentType: MediaType('application', 'epub+zip'),
      ),
    );

    final streamed = await _client.send(request);
    if (streamed.statusCode != 200 && streamed.statusCode != 204) {
      throw HttpException('BookFusion storage upload failed (${streamed.statusCode}).');
    }
  }

  _MultipartFormDataRequest _buildMetadataRequest(
    String method,
    Uri uri,
    Fic fic, {
    String? key,
    String? digest,
    Uint8List? coverBytes,
  }) {
    final request = _MultipartFormDataRequest(method, uri);
    if (key != null) request.fields.add(MapEntry('key', key));
    if (digest != null) request.fields.add(MapEntry('digest', digest));
    request.fields.addAll([
      MapEntry('metadata[title]', fic.title),
      MapEntry('metadata[summary]', fic.description ?? ''),
      MapEntry('metadata[author_list][]', fic.author),
    ]);

    for (final tag in _decodeTags(fic.tags)) {
      request.fields.add(MapEntry('metadata[tag_list][]', tag));
    }

    if (coverBytes != null && coverBytes.isNotEmpty) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'metadata[cover]',
          coverBytes,
          filename: 'cover.png',
          contentType: MediaType('image', 'png'),
        ),
      );
    }

    return request;
  }

  Map<String, String> _authHeaders(String apiKey) {
    final credentials = base64Encode(utf8.encode('$apiKey:'));
    return {
      'Authorization': 'Basic $credentials',
      'User-Agent': 'FicShelf/1.0.0 +admin@ficshelf.app',
    };
  }

  List<String> _decodeTags(String tags) {
    final decoded = jsonDecode(tags);
    if (decoded is! List) return const [];
    return decoded.whereType<String>().toList(growable: false);
  }
}

class _MultipartFormDataRequest extends http.BaseRequest {
  final List<MapEntry<String, String>> fields = [];
  final List<http.MultipartFile> files = [];

  _MultipartFormDataRequest(super.method, super.url);

  @override
  http.ByteStream finalize() {
    final boundary = '----dart-boundary-${DateTime.now().microsecondsSinceEpoch}';
    headers['content-type'] = 'multipart/form-data; boundary=$boundary';
    super.finalize();

    Stream<List<int>> stream() async* {
      const line = [13, 10];
      final separator = utf8.encode('--$boundary\r\n');
      for (final field in fields) {
        yield separator;
        yield utf8.encode('content-disposition: form-data; name="${field.key}"\r\n\r\n');
        yield utf8.encode(field.value);
        yield line;
      }
      for (final file in files) {
        yield separator;
        yield utf8.encode(
          'content-type: ${file.contentType}\r\n'
          'content-disposition: form-data; name="${file.field}"'
          '${file.filename != null ? '; filename="${file.filename}"' : ''}\r\n\r\n',
        );
        yield* file.finalize();
        yield line;
      }
      yield utf8.encode('--$boundary--\r\n');
    }

    return http.ByteStream(stream());
  }
}
