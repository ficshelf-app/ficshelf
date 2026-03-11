import 'package:dio/dio.dart';
import 'package:dio_smart_retry/dio_smart_retry.dart';
import 'package:ficshelf/models/meta.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:legalize/legalize.dart';

class DownloadedFic {
  final String path;
  final Uint8List bytes;
  final String fileName;

  const DownloadedFic({required this.path, required this.bytes, required this.fileName});
}

@singleton
class FicHubService {
  final Dio _dio;

  FicHubService() : _dio = Dio() {
    _dio.interceptors.add(
      RetryInterceptor(
        dio: _dio,
        retries: 3,
        retryDelays: [
          const Duration(seconds: 1),
          const Duration(seconds: 2),
          const Duration(seconds: 3),
        ],
      ),
    );
  }

  Future<Meta> fetchFicMetadata(Uri uri) async {
    var response = await _dio.get(
      kIsWeb ? "http://localhost:8080/api/v0/epub" : "https://fichub.net/api/v0/epub",
      queryParameters: {"q": uri.toString()},
      options: Options(followRedirects: true, receiveTimeout: const Duration(seconds: 300)),
    );

    return Meta.fromJson(response.data["meta"]);
  }

  Future<DownloadedFic?> downloadFic(Uri uri) async {
    var metaResponse = await _dio.get(
      kIsWeb ? "http://localhost:8080/api/v0/epub" : "https://fichub.net/api/v0/epub",
      queryParameters: {"q": uri.toString()},
      options: Options(followRedirects: true, receiveTimeout: const Duration(seconds: 300)),
    );

    final epubResponse = await _dio.get(
      kIsWeb
          ? "http://localhost:8080${metaResponse.data["epub_url"]}"
          : "https://fichub.net${metaResponse.data["epub_url"]}",
      options: Options(
        responseType: .bytes,
        followRedirects: true,
        receiveTimeout: const Duration(seconds: 300),
      ),
    );

    final fileName = legalizeFilename(
      "${metaResponse.data["meta"]["title"]} - ${metaResponse.data["meta"]["author"]}",
    );
    final bytes = Uint8List.fromList(.from(epubResponse.data));
    final fun = kIsWeb ? FileSaver.instance.saveFile : FileSaver.instance.saveAs;
    final path = await fun(name: fileName, bytes: bytes, fileExtension: 'epub', mimeType: .epub);

    if (path == null || path.isEmpty) return null;

    return DownloadedFic(path: path, bytes: bytes, fileName: '$fileName.epub');
  }
}
