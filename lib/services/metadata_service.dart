import 'dart:typed_data';

import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/core/app_info.dart';
import 'package:ficshelf/core/database/refresh_dao.dart';
import 'package:ficshelf/core/network/dto/meta.dart';
import 'package:ficshelf/core/utils/downloads.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:injectable/injectable.dart';
import 'package:legalize/legalize.dart';

const ficshelfFichubUserAgent = 'FicShelf/$appVersion (contact@ficshelf.app)';

@singleton
class MetadataService {
  new(this._settings, this._ficfetch, [this._fileSaver = platformFileSave, this._refreshDao]);
  final FicfetchClient _ficfetch;
  final FicFileSaver _fileSaver;
  final Settings _settings;
  final RefreshDao? _refreshDao;

  DownloadedFic? _cachedDownload;
  Uri? _cachedUri;

  @factoryMethod
  static MetadataService create(
    Settings settings,
    FicfetchClient ficfetch,
    RefreshDao refreshDao,
  ) => MetadataService(settings, ficfetch, platformFileSave, refreshDao);

  Future<Ao3AuthSession> loginAo3({required String username, required String password}) async {
    final session = await _ficfetch.loginAo3(username: username, password: password);
    await _settings.saveAo3Credentials(username: username, password: password);
    await _settings.saveAo3Session(session.sessionToken, session.username ?? username);
    await _refreshDao?.resumeAuthRequired();
    return session;
  }

  Future<String?> _readAo3Token() async {
    final session = await _settings.readAo3Session();
    return (session != null && session.trim().isNotEmpty) ? session.trim() : null;
  }

  Future<String?> _renewAo3Token() async {
    final creds = await _settings.readAo3Credentials();
    if (creds == null) return null;
    try {
      final session = await _ficfetch.loginAo3(username: creds.username, password: creds.password);
      await _settings.saveAo3Session(session.sessionToken, session.username ?? creds.username);
      return session.sessionToken;
    } catch (_) {
      return null;
    }
  }

  Future<T> _withSessionRetry<T>({
    required Future<String?> Function() readToken,
    required Future<String?> Function() renewToken,
    required Future<T> Function(String? token) action,
  }) async {
    try {
      return await action(await readToken());
    } on AuthRequiredException {
      final newToken = await renewToken();
      if (newToken == null) rethrow;
      return await action(newToken);
    }
  }

  Future<String> loginFfn({required String email, required String password}) async {
    final token = await _ficfetch.loginFfn(email: email, password: password);
    await _settings.saveFfnCredentials(email: email, password: password);
    await _settings.saveFfnSession(token);
    await _refreshDao?.resumeAuthRequired();
    return token;
  }

  Future<String?> _readFfnToken() async {
    final session = await _settings.readFfnSession();
    return (session != null && session.trim().isNotEmpty) ? session.trim() : null;
  }

  Future<String?> _renewFfnToken() async {
    final creds = await _settings.readFfnCredentials();
    if (creds == null) return null;
    try {
      return await loginFfn(email: creds.email, password: creds.password);
    } on AuthFailedException {
      await _settings.clearFfn();
      return null;
    } catch (_) {
      return null;
    }
  }

  // FFN can still be scraped anonymously, so an unrenewable token degrades to a tokenless call.
  Future<T> _withSession<T>(
    Uri uri,
    Future<T> Function({String? ao3Token, String? ffnToken}) call,
  ) async {
    if (normalizeUrl(uri.toString()).site != Site.ffn) {
      return await _withSessionRetry(
        readToken: _readAo3Token,
        renewToken: _renewAo3Token,
        action: (token) => call(ao3Token: token),
      );
    }
    try {
      return await _withSessionRetry(
        readToken: _readFfnToken,
        renewToken: _renewFfnToken,
        action: (token) => call(ffnToken: token),
      );
    } on AuthRequiredException {
      return await call();
    }
  }

  Future<Meta> fetchFicMetadata(
    Uri uri, {
    void Function(FicSource source)? onSource,
    bool? raceSources,
    FicSource? source,
  }) {
    return _withSession(uri, ({ao3Token, ffnToken}) async {
      final metadata = await _ficfetch.fetchMetadata(
        uri.toString(),
        ao3SessionToken: ao3Token,
        ffnSessionToken: ffnToken,
        useFichub: _settings.fichubEnabled.value,
        raceSources: raceSources ?? _settings.raceSources.value,
        fichubUserAgent: ficshelfFichubUserAgent,
        onSource: onSource,
        source: source,
      );
      return Meta.fromFicMetadata(metadata);
    });
  }

  void clearCache() {
    _cachedDownload = null;
    _cachedUri = null;
  }

  Future<DownloadedFic> downloadFic(
    Uri uri, {
    Uint8List? coverImage,
    void Function(FicSource source)? onSource,
  }) async {
    if (uri == _cachedUri && _cachedDownload != null) {
      return _cachedDownload!;
    }

    final epub = await _withSession(
      uri,
      ({ao3Token, ffnToken}) => _ficfetch.downloadEpub(
        uri.toString(),
        ao3SessionToken: ao3Token,
        ffnSessionToken: ffnToken,
        useFichub: _settings.fichubEnabled.value,
        raceSources: _settings.raceSources.value,
        fichubUserAgent: ficshelfFichubUserAgent,
        coverImage: coverImage,
        onSource: onSource,
      ),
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

  Future<String?> saveDownloadedFic(DownloadedFic download) {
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
