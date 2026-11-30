import 'package:curl_impersonate_dart/curl_impersonate_dart.dart';
import 'package:ficfetch/ficfetch.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart' show IOClient;

http.Client createFicfetchHttpClient() {
  return CurlImpersonateClient(defaultImpersonate: BrowserProfile.firefox);
}

FfnApiClient createFfnApiClient() => const FfnApiClient();

/// Returns a [FicfetchProxyClient] that races requests through the API proxy.
///
/// Used as the `FicfetchClient.proxyClient` so that proxy-backed fetches
/// can win the race before the direct client exhausts its Cloudflare retries.
http.Client? createFicfetchProxyClient() {
  return FicfetchProxyClient(
    inner: IOClient(),
    proxyBase: const String.fromEnvironment(
      'FICFETCH_PROXY_URL',
      defaultValue: 'https://api.ficshelf.app',
    ),
  );
}
