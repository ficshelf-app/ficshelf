import 'dart:async';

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
/// Optionally accepts a [proxyClient] for racing. When both clients
/// are provided, [Future.any] races the direct client against the proxy —
/// the first successful result wins, so a proxy-backed fetch isn't
/// slowed down by direct-client Cloudflare retries.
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
  /// If [proxyClient] is provided, requests are raced with [Future.any]
  /// between the two clients so the proxy can win before the direct
  /// client exhausts its retries on Cloudflare blocks.
  FicfetchClient(this._httpClient, {Client? proxyClient})
      : _proxyClient = proxyClient;

  /// Fetches metadata for the fanfiction at [url].
  ///
  /// If [proxyClient] was provided at construction time, both the primary
  /// client and the proxy are raced with [Future.any] — the first to
  /// return a result wins. This avoids waiting for the direct client's
  /// Cloudflare retries to exhaust when the proxy already has the data.
  ///
  /// Optionally accepts an [ao3SessionToken] for accessing restricted AO3
  /// works. The token is sent as `_otwarchive_session=<token>` cookie.
  ///
  /// Throws [UnsupportedUrlError] if the URL host is not recognized.
  /// Throws [AuthRequiredError] if the story requires authentication.
  /// Throws [StoryNotFoundError] if the story does not exist.
  /// Throws [ParseError] if the response cannot be parsed into metadata.
  /// Throws [FetchError] if both clients fail to fetch the story.
  Future<FicMetadata> fetchMetadata(
    String url, {
    String? ao3SessionToken,
  }) async {
    // Only race the proxy for sites with bot protection (AO3 rate-limiting,
    // FFN Cloudflare). SIYE has no such protection — racing is wasteful.
    final normalized = normalizeUrl(url);
    if (normalized.site == Site.siye) {
      return _dispatch(_httpClient, url, ao3SessionToken);
    }

    if (_proxyClient == null) {
      return _dispatch(_httpClient, url, ao3SessionToken);
    }

    return _raceFirstSuccess([
      () => _dispatch(_httpClient, url, ao3SessionToken),
      () => _dispatch(_proxyClient, url, ao3SessionToken),
    ]);
  }

  /// Races multiple async operations, returning the first successful result.
  ///
  /// Unlike [Future.any] (which completes on first completion, error or
  /// success), this only resolves on the first *success*. Errors from
  /// losing futures are suppressed; if all futures fail, the first error
  /// is rethrown.
  static Future<T> _raceFirstSuccess<T>(
    List<Future<T> Function()> factories,
  ) async {
    final completer = Completer<T>();
    var pending = factories.length;
    Object? firstError;
    StackTrace? firstStack;

    for (final factory in factories) {
      factory().then((result) {
        if (!completer.isCompleted) completer.complete(result);
      }, onError: (error, stack) {
        firstError ??= error;
        firstStack ??= stack;
        pending--;
        if (pending == 0 && !completer.isCompleted) {
          completer.completeError(firstError!, firstStack!);
        }
      });
    }

    return completer.future;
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
