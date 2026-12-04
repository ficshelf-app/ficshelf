import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/core/database/refresh_dao.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class FakeRefreshDao extends Fake implements RefreshDao {
  @override
  Future<void> resumeAuthRequired() async {}
}

/// A [FicfetchClient] that returns a fixed [FicMetadata] response.
class FakeFicfetchClient extends FicfetchClient {
  new([this._nextResult]) : super(MockClient((_) async => http.Response('', 500)));
  final FicMetadata? _nextResult;
  String? lastUrl;
  String? lastSessionToken;
  int loginCalls = 0;
  Ao3AuthSession? loginResult;
  Exception? nextFetchError;
  int fetchCalls = 0;
  Exception? nextDownloadError;
  int downloadCalls = 0;
  FicEpub? nextEpubResult;
  String? lastFfnSessionToken;
  bool? lastUseFichub;
  bool? lastRaceSources;
  FicSource source = FicSource.direct;
  int ffnLoginCalls = 0;
  Exception? ffnLoginError;

  @override
  Future<String> loginFfn({required String email, required String password}) async {
    ffnLoginCalls++;
    if (ffnLoginError != null) throw ffnLoginError!;
    return 'ffn-token-$email';
  }

  @override
  Future<FicMetadata> fetchMetadata(
    String url, {
    String? ao3SessionToken,
    String? ffnSessionToken,
    Map<String, String>? headers,
    String? fichubUserAgent,
    bool useFichub = true,
    void Function(FicSource source)? onSource,
    bool raceSources = true,
    FicSource? source,
  }) async {
    fetchCalls++;
    onSource?.call(this.source);
    lastRaceSources = raceSources;
    lastUseFichub = useFichub;
    lastUrl = url;
    lastSessionToken = ao3SessionToken;
    lastFfnSessionToken = ffnSessionToken;
    if (nextFetchError != null) {
      final err = nextFetchError!;
      nextFetchError = null;
      throw err;
    }
    return _nextResult!;
  }

  @override
  Future<FicEpub> downloadEpub(
    String url, {
    String? ao3SessionToken,
    String? ffnSessionToken,
    Map<String, String>? headers,
    String? fichubUserAgent,
    bool useFichub = true,
    Duration chapterDelay = const Duration(seconds: 1),
    Uint8List? coverImage,
    void Function(FicSource source)? onSource,
    bool raceSources = true,
  }) async {
    downloadCalls++;
    onSource?.call(source);
    lastRaceSources = raceSources;
    lastUseFichub = useFichub;
    lastUrl = url;
    lastSessionToken = ao3SessionToken;
    lastFfnSessionToken = ffnSessionToken;
    if (nextDownloadError != null) {
      final err = nextDownloadError!;
      nextDownloadError = null;
      throw err;
    }
    return nextEpubResult ?? FicEpub(bytes: Uint8List.fromList([1, 2, 3]), fileName: 'Test.epub');
  }

  @override
  Future<Ao3AuthSession> loginAo3({
    required String username,
    required String password,
    bool rememberMe = true,
  }) async {
    loginCalls++;
    return loginResult ?? Ao3AuthSession(sessionToken: 'token-$username', username: username);
  }
}
