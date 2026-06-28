/// Native (iOS/Android) implementation: returns a [CurlImpersonateClient]
/// with browser TLS/JA3 fingerprint impersonation.
///
/// On unsupported desktop platforms, falls back to the standard [http.Client].
import 'package:curl_impersonate_dart/curl_impersonate_dart.dart';
import 'package:http/http.dart' as http;

http.Client createFicfetchHttpClient() {
  return CurlImpersonateClient(defaultImpersonate: BrowserProfile.chromeAndroid);
}
