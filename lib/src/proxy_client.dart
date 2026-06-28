import 'package:http/http.dart';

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
  FicfetchProxyClient({
    required Client inner,
    required String proxyBase,
  })  : _inner = inner,
        _proxyBase = proxyBase.endsWith('/')
            ? proxyBase.substring(0, proxyBase.length - 1)
            : proxyBase;

  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    final targetUrl = Uri.encodeComponent(request.url.toString());

    // Rewrite the request to go through the proxy's /fetch endpoint.
    // The proxy forwards Accept, Accept-Language, Referer, Origin, and Cookie
    // headers to the target fanfiction site.
    final proxyUri = Uri.parse('$_proxyBase/fetch?url=$targetUrl');

    // Copy headers from the original request so the proxy can forward them.
    final headers = Map<String, String>.from(request.headers);
    headers['host'] = proxyUri.host;

    final proxyRequest = Request(request.method, proxyUri)
      ..headers.addAll(headers);

    return _inner.send(proxyRequest);
  }
}
