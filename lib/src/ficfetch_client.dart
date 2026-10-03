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
/// ## FanFiction.net and TLS fingerprints
///
/// FanFiction.net sits behind Cloudflare, which decides whether to challenge
/// a request primarily from the **TLS fingerprint**, not the HTTP headers.
/// Measured 2026-10-03: stock `curl` is challenged with HTTP 403 even when
/// sent the complete set of browser headers, while `dart:io` is served
/// normally from the same host.
///
/// A plain `IOClient` therefore works today but is one fingerprint change
/// away from being blocked. `CurlImpersonateClient` helps only where its
/// native library actually loads (iOS/Android) — on desktop it silently
/// degrades to a plain `package:http` client, so check `isNative` before
/// assuming a browser fingerprint is in play. A block is reported as a
/// [FetchError], never as [StoryNotFoundError], so a live story is never
/// mistaken for a deleted one.
///
/// See `docs/research/bot_bypass.md` for the measurements.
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
  /// works. The token is sent as `_otwarchive_session=<token>` cookie.  ///
  /// [headers] is merged over the per-site defaults, and currently applies
  /// to FanFiction.net only — it exists so a caller on a plain
  /// (non-impersonating) client can set a browser `User-Agent`. See
  /// [ffnDesktopUserAgent]. Do not pass one when the client impersonates a
  /// browser: its own User-Agent is matched to its TLS fingerprint, and
  /// overriding it invites a block. Headers passed for AO3 or SIYE URLs are
  /// ignored.  ///
  /// Throws [UnsupportedUrlError] if the URL host is not recognized.
  /// Throws [AuthRequiredError] if the story requires authentication.
  /// Throws [StoryNotFoundError] if the story does not exist.
  /// Throws [ParseError] if the page is not a recognisable story page.
  /// Throws [FetchError] if the fetch failed — including a Cloudflare
  /// anti-bot challenge, which is deliberately *not* reported as
  /// [StoryNotFoundError] so that a blocked request is never mistaken for a
  /// deleted story.
  /// Throws [FetchError] if both clients fail to fetch the story.
  Future<FicMetadata> fetchMetadata(
    String url, {
    String? ao3SessionToken,
    Map<String, String>? headers,
  }) async {
    // Only race the proxy for sites with bot protection (AO3 rate-limiting,
    // FFN Cloudflare). SIYE has no such protection — racing is wasteful.
    final normalized = normalizeUrl(url);
    if (normalized.site == Site.siye) {
      return _dispatch(_httpClient, url, ao3SessionToken, headers);
    }

    if (_proxyClient == null) {
      return _dispatch(_httpClient, url, ao3SessionToken, headers);
    }

    return _raceFirstSuccess([
      () => _dispatch(_httpClient, url, ao3SessionToken, headers),
      () => _dispatch(_proxyClient, url, ao3SessionToken, headers),
    ]);
  }

  /// Closes the primary client and the proxy client, if any.
  ///
  /// Callers own the [http.Client] instances they inject, so this is a
  /// convenience for the common case of wanting a single teardown call. It
  /// is safe to call more than once.
  void close() {
    _httpClient.close();
    _proxyClient?.close();
  }

  /// Races multiple async operations, returning the first successful result.
  ///
  /// Unlike [Future.any] (which completes on first completion, error or
  /// success), this only resolves on the first *success*. Errors from losing
  /// futures are suppressed.
  ///
  /// If every future fails, the error thrown is the most *specific* one
  /// rather than whichever happened to arrive first: a definitive answer
  /// (`StoryNotFoundError`, `ParseError`, `AuthRequiredError`) is preferred
  /// over a transient [FetchError]. Otherwise a fast, unhelpful "blocked"
  /// error from one client would mask the real reason the story could not
  /// be fetched.
  static Future<T> _raceFirstSuccess<T>(
    List<Future<T> Function()> factories,
  ) async {
    final completer = Completer<T>();
    var pending = factories.length;
    final errors = <Object>[];
    final stacks = <StackTrace>[];

    for (final factory in factories) {
      factory().then(
        (result) {
          if (!completer.isCompleted) completer.complete(result);
        },
        onError: (Object error, StackTrace stack) {
          errors.add(error);
          stacks.add(stack);
          pending--;
          if (pending == 0 && !completer.isCompleted) {
            completer.completeError(_bestError(errors), stacks.first);
          }
        },
      );
    }

    return completer.future;
  }

  /// Picks the most informative error from a set of failures.
  ///
  /// Transient failures (a block, a timeout) are preferred *last*, because
  /// they tell the caller less than a definitive "this story does not exist".
  static Object _bestError(List<Object> errors) {
    Object? best;
    for (final error in errors) {
      if (best == null || (_rank(error) < _rank(best))) best = error;
    }
    return best!;
  }

  /// Lower rank wins. Non-[FetchError] failures are definitive, so they
  /// outrank a generic fetch failure.
  static int _rank(Object error) => error is FetchError ? 1 : 0;

  /// Routes a URL to the correct scraper using the given [client].
  Future<FicMetadata> _dispatch(
    Client client,
    String url,
    String? sessionToken,
    Map<String, String>? headers,
  ) async {
    final (:canonicalUrl, :site) = normalizeUrl(url);

    // Validate AO3 session token format if provided
    if (site == Site.ao3 &&
        sessionToken != null &&
        !validateSessionToken(sessionToken)) {
      throw UnsupportedUrlError('Invalid AO3 session token');
    }

    switch (site) {
      case Site.ao3:
        return fetchAo3(client, canonicalUrl, sessionToken: sessionToken);
      case Site.ffn:
        return fetchFfn(client, canonicalUrl, headers: headers);
      case Site.siye:
        return fetchSiye(client, canonicalUrl);
    }
  }
}
