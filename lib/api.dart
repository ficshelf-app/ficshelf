import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dio_smart_retry/dio_smart_retry.dart';
import 'package:ficshelf/models/meta.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:legalize/legalize.dart';

class FicHub {
  static Dio? _dio;

  static Dio getDio() {
    if (_dio == null) {
      _dio = Dio();

      _dio!.interceptors.add(
        RetryInterceptor(
          dio: _dio!,
          retries: 3,
          retryDelays: [
            const Duration(seconds: 1),
            const Duration(seconds: 2),
            const Duration(seconds: 3),
          ],
        ),
      );
    }

    return _dio!;
  }

  static Future<Meta> fetchFicMetadata(Uri uri) async {
    final dio = getDio();

    var response = await dio.get(
      kIsWeb ? "http://localhost:8080/api/v0/epub" : "https://fichub.net/api/v0/epub",
      queryParameters: {"q": uri.toString()},
      options: Options(
        followRedirects: true,
        sendTimeout: const Duration(seconds: 6),
        receiveTimeout: const Duration(seconds: 300),
      ),
    );

    return Meta.fromJson(response.data["meta"]);
  }

  static Future<String?> downloadFic(Uri uri) async {
    final dio = getDio();

    var metaResponse = await dio.get(
      kIsWeb ? "http://localhost:8080/api/v0/epub" : "https://fichub.net/api/v0/epub",
      queryParameters: {"q": uri.toString()},
      options: Options(
        followRedirects: true,
        sendTimeout: const Duration(seconds: 6),
        receiveTimeout: const Duration(seconds: 300),
      ),
    );

    final epubResponse = await dio.get(
      kIsWeb
          ? "http://localhost:8080${metaResponse.data["epub_url"]}"
          : "https://fichub.net${metaResponse.data["epub_url"]}",
      options: Options(
        responseType: ResponseType.bytes,
        followRedirects: true,
        sendTimeout: const Duration(seconds: 6),
        receiveTimeout: const Duration(seconds: 300),
      ),
    );

    final fun = kIsWeb ? FileSaver.instance.saveFile : FileSaver.instance.saveAs;

    return fun(
      name: legalizeFilename(
        "${metaResponse.data["meta"]["title"]} - ${metaResponse.data["meta"]["author"]}",
      ),
      bytes: epubResponse.data,
      fileExtension: 'epub',
      mimeType: MimeType.epub,
    );
  }
}
