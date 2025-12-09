import 'package:dio/dio.dart';
import 'package:dio_smart_retry/dio_smart_retry.dart';
import 'package:fic_tracker/models/meta.dart';
import 'package:flutter/foundation.dart';

class FicHub {
  static Dio? dio;

  static Future<Meta> fetchFicMetadata(Uri uri) async {
    if (dio == null) {
      dio = Dio();

      dio!.interceptors.add(
        RetryInterceptor(
          dio: dio!,
          retries: 3,
          retryDelays: [
            const Duration(seconds: 1),
            const Duration(seconds: 2),
            const Duration(seconds: 3),
          ],
        ),
      );
    }

    var response = await dio!.get(
      kIsWeb
          ? "https://cors-anywhere.com/https://fichub.net/api/v0/epub"
          : "https://fichub.net/api/v0/epub",
      queryParameters: {"q": uri.toString()},
      options: Options(
        followRedirects: true,
        sendTimeout: const Duration(seconds: 6),
        receiveTimeout: const Duration(seconds: 300),
        headers: kIsWeb ? {} : {"User-Agent": "fichub_cli/1.0.0"},
      ),
    );

    return Meta.fromJson(response.data["meta"]);
  }
}
