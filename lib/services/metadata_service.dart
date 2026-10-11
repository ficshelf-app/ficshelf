import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/core/utils/downloads.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/core/network/dto/meta.dart';
import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:legalize/legalize.dart';

@singleton
class MetadataService {
  final FicfetchClient _ficfetch;
  final FicFileSaver _fileSaver;
  final Settings _settings;

  DownloadedFic? _cachedDownload;
  Uri? _cachedUri;

  MetadataService(this._settings, this._ficfetch, [Dio? _dio, this._fileSaver = platformFileSave]);

  @factoryMethod
  static MetadataService create(Settings settings, FicfetchClient ficfetch, [Dio? dio]) =>
      MetadataService(settings, ficfetch, dio);

  Future<Meta> fetchFicMetadata(Uri uri) async {
    final ao3Session = await _settings.readAo3Session();
    final metadata = await _ficfetch.fetchMetadata(
      uri.toString(),
      ao3SessionToken: (ao3Session != null && ao3Session.trim().isNotEmpty)
          ? ao3Session.trim()
          : null,
    );
    return Meta.fromFicMetadata(metadata);
  }

  Future<DownloadedFic> downloadFic(Uri uri) async {
    if (uri == _cachedUri && _cachedDownload != null) {
      return _cachedDownload!;
    }

    final ao3Session = await _settings.readAo3Session();
    final epub = await _ficfetch.downloadEpub(
      uri.toString(),
      ao3SessionToken: (ao3Session != null && ao3Session.trim().isNotEmpty)
          ? ao3Session.trim()
          : null,
    );

    final extensionIndex = epub.fileName.lastIndexOf('.');
    final baseName = extensionIndex == -1
        ? epub.fileName
        : epub.fileName.substring(0, extensionIndex);
    final fileName = legalizeFilename(baseName);

    final download = DownloadedFic(bytes: epub.bytes, fileName: '$fileName.epub');
    _cachedDownload = download;
    _cachedUri = uri;
    return download;
  }

  Future<String?> saveDownloadedFic(DownloadedFic download) async {
    final extensionIndex = download.fileName.lastIndexOf('.');
    final name = extensionIndex == -1
        ? download.fileName
        : download.fileName.substring(0, extensionIndex);
    final fileExtension = extensionIndex == -1
        ? 'epub'
        : download.fileName.substring(extensionIndex + 1);

    return _fileSaver(name: name, bytes: download.bytes, fileExtension: fileExtension);
  }
}
