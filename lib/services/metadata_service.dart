import 'dart:convert';
import 'dart:typed_data';

import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/core/utils/downloads.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/features/fics/data/meta.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:injectable/injectable.dart';
import 'package:legalize/legalize.dart';

@singleton
class MetadataService {
  static final String _baseUrl = dotenv.env['FICHUB_BASE_URL'] ?? 'https://fichub.net';

  final FicfetchClient _ficfetch;
  final http.Client _httpClient;
  final FicFileSaver _fileSaver;
  final Settings _settings;

  DownloadedFic? _cachedDownload;
  Uri? _cachedUri;

  MetadataService(
    this._settings,
    this._ficfetch,
    @Named('fichub') this._httpClient, [
    this._fileSaver = platformFileSave,
  ]);

  @factoryMethod
  static MetadataService create(
    Settings settings,
    FicfetchClient ficfetch,
    @Named('fichub') http.Client httpClient,
  ) => MetadataService(settings, ficfetch, httpClient);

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

    final metaResponse = await _httpClient.get(
      .parse('$_baseUrl/api/v0/epub?q=${Uri.encodeQueryComponent(uri.toString())}'),
    );
    if (metaResponse.statusCode != 200) {
      throw Exception('Book metadata request failed (${metaResponse.statusCode})');
    }

    final metaData = jsonDecode(metaResponse.body) as Map<String, dynamic>;
    if (metaData["err"] != 0) throw Exception("${metaData["msg"]}");

    final epubResponse = await _httpClient.get(.parse('$_baseUrl${metaData["epub_url"]}'));
    if (epubResponse.statusCode != 200) {
      throw Exception('Book download request failed (${epubResponse.statusCode})');
    }

    final fileName = legalizeFilename(
      "${metaData["meta"]["title"]} - ${metaData["meta"]["author"]}",
    );
    final bytes = Uint8List.fromList(epubResponse.bodyBytes);

    final download = DownloadedFic(bytes: bytes, fileName: '$fileName.epub');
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
