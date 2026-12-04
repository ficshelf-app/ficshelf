import 'dart:convert';

import 'package:http/http.dart';

import 'exceptions.dart';
import 'models.dart';
import 'scrapers/common.dart';

/// An [http.BaseClient] that routes all requests through a FicFetch proxy.
///
/// Use this in Flutter web apps to overcome CORS — the proxy fetches raw HTML
/// from the fanfiction site and returns it, so the library's parsers run
/// entirely client-side.
///
/// ```dart
/// import 'package:http/browser_client.dart' show BrowserClient;
///
/// final proxy = FicfetchProxyClient(
///   inner: BrowserClient(),
///   proxyBase: 'https://api.ficshelf.app',
/// );
/// final client = FicfetchClient(proxy);
/// final meta = await client.fetchMetadata('https://archiveofourown.org/works/12345');
/// ```
class FicfetchProxyClient extends BaseClient {
  final Client _inner;
  final String _proxyBase;

  /// Creates a proxy client.
  ///
  /// [inner] is the HTTP client used to reach the proxy server itself
  /// (e.g. [BrowserClient] on web, or [IOClient] natively).
  ///
  /// [proxyBase] is the root URL of the proxy server, e.g.
  /// `https://api.ficshelf.app`.
  FicfetchProxyClient({required Client inner, required String proxyBase})
    : _inner = inner,
      _proxyBase = proxyBase.endsWith('/')
          ? proxyBase.substring(0, proxyBase.length - 1)
          : proxyBase;

  /// Authenticates with AO3 via the proxy server's `/ao3/login` endpoint.
  Future<Ao3AuthSession> loginAo3({
    required String username,
    required String password,
    bool rememberMe = true,
  }) async {
    final proxyUri = Uri.parse('$_proxyBase/ao3/login');
    final response = await _inner.post(
      proxyUri,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({
        'username': username,
        'password': password,
        'remember_me': rememberMe,
      }),
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      return Ao3AuthSession.fromJson(json);
    }

    if (response.statusCode == 401) {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      throw AuthFailedException(
        json['error'] as String? ?? 'Invalid AO3 credentials',
      );
    }

    throw FetchException(
      'AO3 login proxy failed with status ${response.statusCode}',
    );
  }

  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    final targetUrl = Uri.encodeComponent(request.url.toString());

    // Rewrite the request to go through the proxy's /fetch endpoint.
    final proxyUri = Uri.parse('$_proxyBase/fetch?url=$targetUrl');

    // Extract the AO3 session token from the Cookie header (set by the
    // library's fetchAo3). Browsers strip the Cookie header from JS-initiated
    // requests, so we repackage it as X-AO3-Session which is not forbidden.
    // The proxy server converts it back to a Cookie header when forwarding
    // to the target.
    final headers = <String, String>{};
    final cookie = request.headers['cookie'];
    if (cookie != null) {
      final token = extractCookie(cookie, '_otwarchive_session');
      if (token != null) {
        headers['x-ao3-session'] = token;
      }
      final tos = extractCookie(cookie, 'accepted_tos');
      if (tos != null) {
        headers['x-ao3-accepted-tos'] = tos;
      }
    }

    // Only forward headers that browsers allow JS to set.
    // Origin, Referer, Cookie, and User-Agent are browser-controlled
    // (forbidden headers) — the proxy generates them server-side instead.
    for (final name in ['accept', 'accept-language']) {
      final value = request.headers[name];
      if (value != null) headers[name] = value;
    }

    headers['host'] = proxyUri.host;

    final proxyRequest = Request(request.method, proxyUri)
      ..headers.addAll(headers);

    return _inner.send(proxyRequest);
  }
}
