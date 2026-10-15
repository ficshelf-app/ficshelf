import 'dart:typed_data';

import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/core/utils/downloads.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/core/network/dto/meta.dart';
import 'package:injectable/injectable.dart';
import 'package:legalize/legalize.dart';

@singleton
class MetadataService {
  final FicfetchClient _ficfetch;
  final FicFileSaver _fileSaver;
  final Settings _settings;

  DownloadedFic? _cachedDownload;
  Uri? _cachedUri;

  MetadataService(this._settings, this._ficfetch, [this._fileSaver = platformFileSave]);

  @factoryMethod
  static MetadataService create(Settings settings, FicfetchClient ficfetch) =>
      MetadataService(settings, ficfetch);

  Future<Ao3AuthSession> loginAo3({required String username, required String password}) async {
    final session = await _ficfetch.loginAo3(username: username, password: password);
    await _settings.saveAo3Credentials(username: username, password: password);
    await _settings.saveAo3Session(session.sessionToken, session.username ?? username);
    return session;
  }

  Future<String?> _reauthenticateAo3(({String username, String password}) creds) async {
    try {
      final session = await _ficfetch.loginAo3(username: creds.username, password: creds.password);
      await _settings.saveAo3Session(session.sessionToken, session.username ?? creds.username);
      return session.sessionToken;
    } catch (_) {
      return null;
    }
  }

  Future<T> _withAo3SessionRetry<T>({
    required Uri uri,
    required Future<T> Function(String? sessionToken) action,
  }) async {
    final ao3Session = await _settings.readAo3Session();
    final token = (ao3Session != null && ao3Session.trim().isNotEmpty) ? ao3Session.trim() : null;

    try {
      return await action(token);
    } on AuthRequiredError {
      final creds = await _settings.readAo3Credentials();
      if (creds != null) {
        final newToken = await _reauthenticateAo3(creds);
        if (newToken != null) {
          return await action(newToken);
        }
      }
      rethrow;
    }
  }

  Future<Meta> fetchFicMetadata(Uri uri) async {
    return _withAo3SessionRetry(
      uri: uri,
      action: (token) async {
        final metadata = await _ficfetch.fetchMetadata(uri.toString(), ao3SessionToken: token);
        return Meta.fromFicMetadata(metadata);
      },
    );
  }

  Future<DownloadedFic> downloadFic(Uri uri, {Uint8List? coverImage}) async {
    if (uri == _cachedUri && _cachedDownload != null) {
      return _cachedDownload!;
    }

    final epub = await _withAo3SessionRetry(
      uri: uri,
      action: (token) =>
          _ficfetch.downloadEpub(uri.toString(), ao3SessionToken: token, coverImage: coverImage),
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
