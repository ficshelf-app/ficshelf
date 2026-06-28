import 'package:http/http.dart';

/// An [http.Client] that routes all requests through a proxy server.
///
/// Each request is rewritten as `GET $proxyUrl/fetch?url=<encoded>` and the
/// proxy returns the raw response body from the target URL. This lets web
/// clients bypass CORS restrictions by proxying through a same-origin or
/// CORS-enabled endpoint.
///
/// ```dart
/// final client = FicfetchProxyClient('https://api.ficshelf.app');
/// final response = await client.get(Uri.parse('https://archiveofourown.org/works/16957743'));
/// ```
class FicfetchProxyClient extends BaseClient {
  final String _proxyUrl;

  /// Creates a proxy client that routes requests through [proxyUrl].
  ///
  /// The proxy is expected to implement a `GET /metadata?url=<encoded>` endpoint
  /// that forwards the request and returns the raw response body.
  FicfetchProxyClient(this._proxyUrl);

  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    final proxyUri = Uri.parse(
      '$_proxyUrl/metadata',
    ).replace(queryParameters: {'url': request.url.toString()});

    final proxyRequest = Request('GET', proxyUri);

    // Forward headers that the proxy may need (e.g. Cookie for AO3 sessions)
    for (final header in request.headers.entries) {
      proxyRequest.headers[header.key] = header.value;
    }

    final response = await Client().send(proxyRequest);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final body = await response.stream.bytesToString();
      throw ClientException('Proxy returned status ${response.statusCode}: $body', proxyUri);
    }

    return response;
  }
}
