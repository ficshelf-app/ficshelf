/// Web implementation: returns a [FicfetchProxyClient] that routes requests
/// through the proxy at [proxyUrl].
///
/// Never imports `curl_impersonate_dart` or `dart:ffi`.
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import 'ficfetch_proxy_client.dart';

http.Client createFicfetchHttpClient() {
  return FicfetchProxyClient(
    dotenv.env['FICFETCH_PROXY_URL'] ?? 'https://api.ficshelf.app',
  );
}
