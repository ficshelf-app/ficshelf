/// Web / Wasm implementation: returns a [FicfetchProxyClient] that routes
/// requests through the proxy at [proxyBase] using [BrowserClient].
///
/// Never imports `curl_impersonate_dart` or `dart:ffi`.
library;

import 'package:ficfetch/ficfetch.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/browser_client.dart' show BrowserClient;
import 'package:http/http.dart' as http;

http.Client createFicfetchHttpClient() {
  return FicfetchProxyClient(
    inner: BrowserClient(),
    proxyBase: dotenv.env['FICFETCH_PROXY_URL'] ?? 'https://api.ficshelf.app',
  );
}

/// No separate proxy client on web — the primary client already routes
/// everything through the API proxy.
http.Client? createFicfetchProxyClient() => null;
