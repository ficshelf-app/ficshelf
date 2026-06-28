import 'package:http/http.dart';

import 'exceptions.dart';
import 'models.dart';
import 'normalize.dart';
import 'scrapers/ao3.dart';
import 'scrapers/fanfiction_net.dart';
import 'scrapers/siye.dart';

/// Main entry point for scraping fanfiction metadata.
///
/// Takes an [http.Client] for dependency injection, allowing native clients
/// to use [IOClient] while web clients can use a custom proxy-based client
/// to overcome CORS limitations.
///
/// ```dart
/// // Native (Flutter/Dart VM)
/// final client = FicfetchClient(IOClient());
///
/// // Web (via proxy)
/// final proxyClient = ProxyClient('https://my-proxy.example.com');
/// final client = FicfetchClient(proxyClient);
///
/// final meta = await client.fetchMetadata(
///   'https://archiveofourown.org/works/16957743',
/// );
/// ```
class FicfetchClient {
  final Client _httpClient;

  /// Creates a new [FicfetchClient] that uses [httpClient] for all requests.
  FicfetchClient(this._httpClient);

  /// Fetches metadata for the fanfiction at [url].
  ///
  /// Optionally accepts an [ao3SessionToken] for accessing restricted AO3
  /// works. The token is sent as `_otwarchive_session=<token>` cookie.
  ///
  /// Throws [UnsupportedUrlError] if the URL host is not recognized.
  /// Throws [AuthRequiredError] if the story requires authentication.
  /// Throws [StoryNotFoundError] if the story does not exist.
  /// Throws [ParseError] if the response cannot be parsed into metadata.
  /// Throws [FetchError] if the upstream fetch fails.
  Future<FicMetadata> fetchMetadata(
    String url, {
    String? ao3SessionToken,
  }) async {
    final (:canonicalUrl, :site) = normalizeUrl(url);

    // Validate AO3 session token format if provided
    if (ao3SessionToken != null) {
      if (site != Site.ao3) {
        throw UnsupportedUrlError(
          'Session token only supported for AO3 URLs',
        );
      }
      if (!validateSessionToken(ao3SessionToken)) {
        throw UnsupportedUrlError('Invalid AO3 session token');
      }
    }

    switch (site) {
      case Site.ao3:
        return fetchAo3(
          _httpClient,
          canonicalUrl,
          sessionToken: ao3SessionToken,
        );
      case Site.fanfictionNet:
        return fetchFfn(_httpClient, canonicalUrl);
      case Site.siye:
        return fetchSiye(_httpClient, canonicalUrl);
    }
  }
}
