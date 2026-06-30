import 'package:http/http.dart';

import 'exceptions.dart';
import 'models.dart';
import 'normalize.dart';
import 'scrapers/ao3.dart';
import 'scrapers/ffn.dart';
import 'scrapers/siye.dart';

/// Main entry point for scraping fanfiction metadata.
///
/// Takes an [http.Client] for dependency injection, allowing native clients
/// to use [IOClient] while web clients can use a custom proxy-based client
/// to overcome CORS limitations.
///
/// Optionally accepts a [proxyClient] for automatic fallback. When the
/// primary [httpClient] encounters a [FetchError] (e.g. Cloudflare 403),
/// the client retries once through the proxy.
///
/// ```dart
/// // Native (Flutter/Dart VM)
/// final client = FicfetchClient(IOClient());
///
/// // Native with proxy fallback for Cloudflare bypass
/// final client = FicfetchClient(
///   IOClient(),
///   proxyClient: CurlImpersonateClient(),
/// );
///
/// final meta = await client.fetchMetadata(
///   'https://archiveofourown.org/works/16957743',
/// );
/// ```
class FicfetchClient {
  final Client _httpClient;
  final Client? _proxyClient;

  /// Creates a new [FicfetchClient] that uses [httpClient] for all requests.
  ///
  /// If [proxyClient] is provided, it is used as a fallback when the
  /// primary client encounters a [FetchError] (e.g. a Cloudflare block).
  FicfetchClient(this._httpClient, {Client? proxyClient})
      : _proxyClient = proxyClient;

  /// Fetches metadata for the fanfiction at [url].
  ///
  /// Optionally accepts an [ao3SessionToken] for accessing restricted AO3
  /// works. The token is sent as `_otwarchive_session=<token>` cookie.
  ///
  /// Throws [UnsupportedUrlError] if the URL host is not recognized.
  /// Throws [AuthRequiredError] if the story requires authentication.
  /// Throws [StoryNotFoundError] if the story does not exist.
  /// Throws [ParseError] if the response cannot be parsed into metadata.
  /// Throws [FetchError] if the upstream fetch fails (including after
  ///   proxy fallback, if configured).
  Future<FicMetadata> fetchMetadata(
    String url, {
    String? ao3SessionToken,
  }) async {
    try {
      return await _dispatch(_httpClient, url, ao3SessionToken);
    } on FetchError {
      if (_proxyClient == null) rethrow;
      return await _dispatch(_proxyClient, url, ao3SessionToken);
    }
  }

  /// Routes a URL to the correct scraper using the given [client].
  Future<FicMetadata> _dispatch(
    Client client,
    String url,
    String? sessionToken,
  ) async {
    final (:canonicalUrl, :site) = normalizeUrl(url);

    // Validate AO3 session token format if provided
    if (site == Site.ao3 && sessionToken != null && !validateSessionToken(sessionToken)) {
      throw UnsupportedUrlError('Invalid AO3 session token');
    }

    switch (site) {
      case Site.ao3:
        return fetchAo3(client, canonicalUrl, sessionToken: sessionToken);
      case Site.ffn:
        return fetchFfn(client, canonicalUrl);
      case Site.siye:
        return fetchSiye(client, canonicalUrl);
    }
  }
}
