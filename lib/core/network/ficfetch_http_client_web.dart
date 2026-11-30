/// Web / Wasm implementation: returns a `FicfetchProxyClient` that routes
/// requests through the proxy at `proxyBase` using `BrowserClient`.
///
/// Never imports `curl_impersonate_dart` or `dart:ffi`.
library;

import 'package:ficfetch/ficfetch.dart';
import 'package:http/browser_client.dart' show BrowserClient;
import 'package:http/http.dart' as http;

const _proxyBase = String.fromEnvironment(
  'FICFETCH_PROXY_URL',
  defaultValue: 'https://api.ficshelf.app',
);

http.Client createFicfetchHttpClient() {
  return FicfetchProxyClient(inner: BrowserClient(), proxyBase: _proxyBase);
}

/// The browser cannot open the raw TCP tunnel itself, so the proxy relays it.
FfnApiClient createFfnApiClient() {
  return FfnApiClient.viaProxy(BrowserClient(), proxyBase: _proxyBase);
}

/// No separate proxy client on web — the primary client already routes
/// everything through the API proxy.
http.Client? createFicfetchProxyClient() => null;
