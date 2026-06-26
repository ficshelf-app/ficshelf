import 'package:dio/dio.dart';
import 'package:dio_smart_retry/dio_smart_retry.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/models/meta.dart';
import 'package:ficshelf/utils/settings.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:injectable/injectable.dart';
import 'package:legalize/legalize.dart';

class DownloadedFic {
  final Uint8List bytes;
  final String fileName;

  const DownloadedFic({required this.bytes, required this.fileName});
}

abstract class FicFileSaver {
  Future<String?> save({
    required String name,
    required Uint8List bytes,
    required String fileExtension,
  });
}

class PlatformFicFileSaver implements FicFileSaver {
  @override
  Future<String?> save({
    required String name,
    required Uint8List bytes,
    required String fileExtension,
  }) {
    final save = kIsWeb ? FileSaver.instance.saveFile : FileSaver.instance.saveAs;
    return save(name: name, bytes: bytes, fileExtension: fileExtension, mimeType: .epub);
  }
}

@singleton
class MetadataService {
  final Dio _dio;
  final FicFileSaver _fileSaver;
  final Settings _settings;
  final String _ficfetchBaseUrl;

  MetadataService({Dio? dio, FicFileSaver? fileSaver, Settings? settings})
    : _dio = dio ?? Dio(),
      _fileSaver = fileSaver ?? PlatformFicFileSaver(),
      _settings = settings ?? getIt<Settings>(),
      _ficfetchBaseUrl = dotenv.isInitialized
          ? (dotenv.maybeGet('FICFETCH_URL') ?? 'http://localhost:8000')
          : 'http://localhost:8000' {
    _dio.options.headers["User-Agent"] = "FicShelf/1.0.0 +admin@ficshelf.app";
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

  @factoryMethod
  static MetadataService create(Settings settings) => MetadataService(settings: settings);

  Future<Meta> fetchFicMetadata(Uri uri) async {
    final ao3Session = await _settings.readAo3Session();
    final response = await _dio.get(
      '$_ficfetchBaseUrl/metadata',
      queryParameters: {'url': uri.toString()},
      options: Options(
        headers: {
          if (ao3Session != null && ao3Session.trim().isNotEmpty)
            'X-AO3-Session': ao3Session.trim(),
        },
        receiveTimeout: const Duration(seconds: 60),
      ),
    );
    return Meta.fromJson(response.data);
  }

  Future<DownloadedFic> downloadFic(Uri uri) async {
    var metaResponse = await _dio.get(
      kIsWeb ? "http://localhost:8080/api/v0/epub" : "https://fichub.net/api/v0/epub",
      queryParameters: {"q": uri.toString()},
      options: Options(followRedirects: true, receiveTimeout: const Duration(seconds: 300)),
    );

    if (metaResponse.data["err"] != 0) throw Exception("${metaResponse.data["msg"]}");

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

    return DownloadedFic(bytes: bytes, fileName: '$fileName.epub');
  }

  Future<String?> saveDownloadedFic(DownloadedFic download) async {
    final extensionIndex = download.fileName.lastIndexOf('.');
    final name = extensionIndex == -1
        ? download.fileName
        : download.fileName.substring(0, extensionIndex);
    final fileExtension = extensionIndex == -1
        ? 'epub'
        : download.fileName.substring(extensionIndex + 1);

    return _fileSaver.save(name: name, bytes: download.bytes, fileExtension: fileExtension);
  }
}
