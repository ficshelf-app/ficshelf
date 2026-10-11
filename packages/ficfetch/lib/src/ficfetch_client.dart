import 'dart:async';

import 'package:http/http.dart';

import 'exceptions.dart';
import 'models.dart';
import 'normalize.dart';
import 'scrapers/ao3.dart';
import 'scrapers/ao3.dart' as ao3;
import 'scrapers/ffn.dart';
import 'scrapers/fichub.dart';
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
/// Set [useFicHub] to add **FicHub** (<https://fichub.net/api>) as a third
/// contestant. FicHub is a third-party archive that has already solved the
/// anti-bot problems this library scrapes around, so it can answer for fics
/// that FanFiction.net's Cloudflare blocks. It is off by default because it
/// means sending the requested URL to another operator; see the constructor
/// docs for the trade-off.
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
  final bool _useFicHub;
  final void Function(String message)? debugLog;

  /// Creates a new [FicfetchClient] that uses [httpClient] for all requests.
  ///
  /// If [proxyClient] is provided, requests are raced with [Future.any]
  /// between the two clients so the proxy can win before the direct
  /// client exhausts its retries on Cloudflare blocks.
  ///
  /// If [useFicHub] is true, FicHub joins the race as a third contestant.
  /// It is **off by default** because enabling it discloses every requested
  /// URL to FicHub, a third party. Note also that a racing winner is not
  /// necessarily a better answer: FicHub's metadata is normalised onto the
  /// same [FicMetadata] shape, but it is their parse of someone else's site,
  /// and it can be staler than a fresh direct scrape.  ///
  /// [debugLog], if given, receives one line per event: every contestant
  /// starting, winning, failing, or failing after the race was decided. When
  /// all contestants fail it receives each contestant's error *and stack
  /// trace* — the rethrown error is usually the least interesting one, so this
  /// is the only way to see why the others lost. Costs nothing when null.
  FicfetchClient(
    this._httpClient, {
    Client? proxyClient,
    bool useFicHub = false,
    this.debugLog,
  }) : _proxyClient = proxyClient,
       _useFicHub = useFicHub;

  /// Fetches metadata for the fanfiction at [url].
  ///
  /// If [proxyClient] was provided at construction time, both the primary
  /// client and the proxy are raced with [Future.any] — the first to
  /// return a result wins. This avoids waiting for the direct client's
  /// Cloudflare retries to exhaust when the proxy already has the data.
  ///
  /// If [FicfetchClient.useFicHub] was enabled, FicHub joins that race as a
  /// third contestant for AO3 and FanFiction.net URLs — see [fichubSupports]
  /// for why SIYE is excluded. Its result is normalised onto the same
  /// [FicMetadata] shape, so a caller cannot tell which contestant won
  /// except through [FicMetadata.source]'s freshness. [fichubUserAgent]
  /// overrides the identifying `User-Agent` sent to FicHub, which their API
  /// docs ask callers to set.  ///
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
    String? fichubUserAgent,
  }) async {
    // Racing is skipped for SIYE, which has no anti-bot protection: firing the
    // direct client alongside the proxy would add a second request that can
    // only lose, since on web the direct one is doomed by CORS anyway. The
    // proxy *replaces* the direct client rather than joining it. FicHub still
    // races below, because it may have the fic cached even when SIYE is slow.
    final normalized = normalizeUrl(url);
    final useProxyOnly = normalized.site == Site.siye && _proxyClient != null;

    if (_proxyClient == null && !_useFicHub) {
      return _dispatch(_httpClient, url, ao3SessionToken, headers);
    }

    final contestants = <({String name, Future<FicMetadata> Function() run})>[
      (
        name: useProxyOnly ? 'proxy (SIYE)' : 'direct',
        run: () => _dispatch(
          // Non-null whenever useProxyOnly is true; final field promotion
          // carries that through the closure.
          useProxyOnly ? _proxyClient : _httpClient,
          url,
          ao3SessionToken,
          headers,
        ),
      ),
    ];

    if (_proxyClient != null && !useProxyOnly) {
      final proxy = _proxyClient;
      contestants.add((
        name: 'proxy',
        run: () => _dispatch(proxy, url, ao3SessionToken, headers),
      ));
    }

    // Listed last so that it never wins the tie-break in [_bestFailure]
    // against an equivalent error from a first-party scraper — our own parse
    // of a site is more authoritative than theirs.
    if (_useFicHub) {
      // fichub.net serves no CORS headers, so on web it is unreachable
      // directly and has to ride the same proxy the fanfiction sites use.
      final transport = _proxyClient ?? _httpClient;
      final canonicalUrl = normalized.canonicalUrl;
      final site = normalized.site;
      contestants.add((
        name: 'FicHub',
        run: () => fetchFichub(
          transport,
          canonicalUrl,
          canonicalUrl: canonicalUrl,
          site: site,
          userAgent: fichubUserAgent,
        ),
      ));
    }

    return _raceFirstSuccess(contestants, debugLog: debugLog);
  }

  /// Downloads an EPUB for the fanfiction at [url].
  ///
  /// Currently resolves via the FicHub backend. On web where FicHub lacks CORS
  /// headers, requests route through [proxyClient] if provided.
  ///
  /// Throws [UnsupportedUrlError] if the URL host is not recognized.
  /// Throws [FetchError] if the fetch or EPUB download fails.
  Future<FicEpub> downloadEpub(
    String url, {
    String? ao3SessionToken,
    String? fichubUserAgent,
  }) async {
    final (:canonicalUrl, :site) = normalizeUrl(url);

    // Validate AO3 session token format if provided
    if (site == Site.ao3 &&
        ao3SessionToken != null &&
        !validateSessionToken(ao3SessionToken)) {
      throw UnsupportedUrlError('Invalid AO3 session token');
    }

    final transport = _proxyClient ?? _httpClient;
    return fetchFichubEpub(
      transport,
      canonicalUrl,
      canonicalUrl: canonicalUrl,
      site: site,
      userAgent: fichubUserAgent,
    );
  }

  /// Authenticates with AO3 using credentials and returns the active [Ao3AuthSession].
  Future<Ao3AuthSession> loginAo3({
    required String username,
    required String password,
    bool rememberMe = true,
  }) {
    // If running on web, _httpClient is FicfetchProxyClient; on native, _proxyClient
    // may be configured alongside _httpClient. Direct client is preferred on native.
    final client = _httpClient;
    return ao3.loginAo3(
      client,
      username: username,
      password: password,
      rememberMe: rememberMe,
    );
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
    List<({String name, Future<T> Function() run})> contestants, {
    void Function(String message)? debugLog,
  }) async {
    if (contestants.isEmpty) {
      // Previously this returned a future that could never complete, leaving
      // the caller hanging forever rather than failing.
      throw StateError('_raceFirstSuccess called with no contestants');
    }

    final completer = Completer<T>();
    final clock = Stopwatch()..start();
    final failures = <({String name, Object error, StackTrace stack})>[];
    var pending = contestants.length;

    void log(String message) => debugLog?.call('[ficfetch] $message');

    void record(String name, Object error, StackTrace stack) {
      failures.add((name: name, error: error, stack: stack));
      pending--;
      log(
        '$name failed after ${clock.elapsedMilliseconds}ms: '
        '${error.runtimeType}: $error',
      );
      if (pending != 0 || completer.isCompleted) return;

      final best = _bestFailure(failures);
      for (final f in failures) {
        log('  ${f.name} -> ${f.error.runtimeType}: ${f.error}');
        for (final line in f.stack.toString().split('\n')) {
          log('      $line');
        }
      }
      log(
        'all ${failures.length} contestants failed; rethrowing '
        '${best.error.runtimeType} from "${best.name}"',
      );
      // The stack travels with the error it belongs to. Pairing the best
      // error with whichever stack happened to arrive first handed the caller
      // a trace for a completely different failure.
      completer.completeError(best.error, best.stack);
    }

    for (final contestant in contestants) {
      final name = contestant.name;
      log('$name starting');

      // Started inside a try: a factory throwing synchronously used to abort
      // the whole race before the remaining contestants were launched, turning
      // one bad contestant into an instant failure for the caller.
      final Future<T> attempt;
      try {
        attempt = contestant.run();
      } catch (error, stack) {
        record(name, error, stack);
        continue;
      }

      attempt.then(
        (result) {
          if (completer.isCompleted) {
            log(
              '$name succeeded after ${clock.elapsedMilliseconds}ms, but '
              'the race was already won',
            );
            return;
          }
          log('$name WON after ${clock.elapsedMilliseconds}ms');
          completer.complete(result);
        },
        onError: (Object error, StackTrace stack) => record(name, error, stack),
      );
    }

    return completer.future;
  }

  /// Picks the most informative failure from a set of failed contestants.
  ///
  /// Transient failures (a block, a timeout) are preferred *last*, because
  /// they tell the caller less than a definitive "this story does not exist".
  static ({String name, Object error, StackTrace stack}) _bestFailure(
    List<({String name, Object error, StackTrace stack})> failures,
  ) {
    var best = failures.first;
    for (final failure in failures) {
      if (_rank(failure.error) < _rank(best.error)) best = failure;
    }
    return best;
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

    return switch (site) {
      Site.ao3 => fetchAo3(client, canonicalUrl, sessionToken: sessionToken),
      Site.ffn => fetchFfn(client, canonicalUrl, headers: headers),
      Site.siye => fetchSiye(client, canonicalUrl),
    };
  }
}
