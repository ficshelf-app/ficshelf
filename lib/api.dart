import 'package:dio/dio.dart';
import 'package:fic_tracker/models/meta.dart';

class FicHub {
  static Dio dio = Dio();

  static Future<Meta> fetchFicMetadata(Uri uri) async {
    var response = await dio.get(
      "https://cors-anywhere.com/https://fichub.net/api/v0/epub",
      queryParameters: {"q": uri.toString()},
      options: Options(
        followRedirects: true,
        sendTimeout: const Duration(seconds: 6),
        receiveTimeout: const Duration(seconds: 300),
        // headers: {"User-Agent": "fichub_cli/1.0.0"},
      ),
    );

    return Meta.fromJson(response.data["meta"]);
  }
}
