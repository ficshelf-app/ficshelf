import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart';

import 'epub/epub_builder.dart';
import 'epub/epub_cover.dart';
import 'exceptions.dart';
import 'ffn/ffn_api_client.dart';
import 'models.dart';
import 'normalize.dart';
import 'scrapers/ao3.dart';
import 'scrapers/ao3.dart' as ao3;
import 'scrapers/ffn.dart';
import 'scrapers/fichub.dart';
import 'scrapers/internal.dart';
import 'scrapers/siye.dart';

typedef _Sourced<T> = ({T value, FicSource source});
typedef _Contestant<T> = ({String name, Future<_Sourced<T>> Function() run});

Future<_Sourced<T>> _from<T>(FicSource source, Future<T> pending) async =>
    (value: await pending, source: source);

/// Main entry point for scraping fanfiction metadata.
///
/// Takes an [http.Client] for dependency injection, allowing native clients
/// to use [IOClient] while web clients can use a custom proxy-based client
/// to overcome CORS limitations.
///
/// Optionally accepts a [proxyClient] for racing. When both clients
/// are provided, the direct client races the proxy — the first successful
/// result wins, so a proxy-backed fetch isn't slowed down by direct-client
/// Cloudflare retries.
///
/// **FicHub** (<https://fichub.net/api>) joins that race as an extra
/// contestant unless a call passes `useFichub: false`. FicHub is a third-party
/// archive that has already solved the anti-bot problems this library scrapes
/// around, so it can answer for fics that FanFiction.net's Cloudflare blocks.
/// Every URL requested while it is enabled is therefore disclosed to FicHub, a
/// third-party operator.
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
  final void Function(String message)? debugLog;
  final FfnApiClient _ffnApi;
  final int? _ffnScrapeLimit;

  /// Creates a new [FicfetchClient] that uses [httpClient] for all requests.
  ///
  /// If [proxyClient] is provided, requests are raced with [Future.any]
  /// between the two clients so the proxy can win before the direct
  /// client exhausts its retries on Cloudflare blocks.
  ///
  /// FicHub joins the race as an extra contestant (see `useFichub`). A racing winner is
  /// not necessarily a better answer: FicHub's metadata is normalised onto the
  /// same [FicMetadata] shape, but it is their parse of someone else's site,
  /// and it can be staler than a fresh direct scrape.
  ///
  /// [debugLog], if given, receives one line per event: every contestant
  /// starting, winning, failing, or failing after the race was decided. When
  /// all contestants fail it receives each contestant's error *and stack
  /// trace* — the rethrown error is usually the least interesting one, so this
  /// is the only way to see why the others lost. Costs nothing when null.
  ///
  /// [ffnApi] talks to FanFiction.net's official app API, which is used for
  /// FFN fics whenever an `ffnSessionToken` is supplied (see [loginFfn]). It
  /// needs raw TCP sockets, so on web it fails and scraping takes over.
  ///
  /// [ffnScrapeLimit], if set, is the longest FanFiction.net story, in
  /// chapters, that is scraped; longer ones throw [ChapterLimitError] unless
  /// the app API serves them. See [ffnScrapeChapterLimit] for the app's value.
  FicfetchClient(
    this._httpClient, {
    Client? proxyClient,
    this.debugLog,
    FfnApiClient ffnApi = const FfnApiClient(),
    int? ffnScrapeLimit,
  }) : _proxyClient = proxyClient,
       _ffnApi = ffnApi,
       _ffnScrapeLimit = ffnScrapeLimit;

  /// Fetches metadata for the fanfiction at [url].
  ///
  /// If [proxyClient] was provided at construction time, both the primary
  /// client and the proxy are raced with [Future.any] — the first to
  /// return a result wins. This avoids waiting for the direct client's
  /// Cloudflare retries to exhaust when the proxy already has the data.
  ///
  /// FicHub joins that race as an extra contestant. Its result is normalised
  /// onto the same [FicMetadata] shape, so a caller cannot tell which
  /// contestant won except through [FicMetadata.source]'s freshness. [fichubUserAgent]
  /// overrides the identifying `User-Agent` sent to FicHub, which their API
  /// docs ask callers to set. Pass `useFichub: false` to keep the URL away from
  /// FicHub entirely.  ///
  /// [onSource], on this and the other fetch methods, is told which
  /// [FicSource] answered.
  ///
  /// With `raceSources: false` the sources are tried one at a time instead:
  /// the FFN app, then the site (direct, then proxy), then FicHub. That is
  /// slower, but a source is only asked when every one before it has failed.
  ///
  /// With a [source], only that source is asked.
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
    String? ffnSessionToken,
    Map<String, String>? headers,
    String? fichubUserAgent,
    bool useFichub = true,
    void Function(FicSource source)? onSource,
    bool raceSources = true,
    FicSource? source,
  }) async {
    bool asks(FicSource candidate) => source == null || source == candidate;
    final normalized = normalizeUrl(url);
    final contestants = <_Contestant<FicMetadata>>[
      if (asks(FicSource.ffnApp) &&
          _usesFfnApp(normalized.site, ffnSessionToken))
        (
          name: 'FFN app',
          run: () => _from(
            FicSource.ffnApp,
            _ffnApi.fetchMetadata(
              normalized.canonicalUrl,
              sessionToken: ffnSessionToken!,
            ),
          ),
        ),
      ..._transportContestants(
        normalized.site,
        (client) => _dispatch(client, url, ao3SessionToken, headers),
        asks: asks,
      ),
    ];

    // Listed last so that it never wins the tie-break in [_bestFailure]
    // against an equivalent error from a first-party scraper — our own parse
    // of a site is more authoritative than theirs.
    // fichub.net serves no CORS headers, so on web it is unreachable
    // directly and has to ride the same proxy the fanfiction sites use.
    final transport = _proxyClient ?? _httpClient;
    final canonicalUrl = normalized.canonicalUrl;
    final site = normalized.site;
    if (useFichub && asks(FicSource.fichub)) {
      contestants.add((
        name: 'FicHub',
        run: () => _from(
          FicSource.fichub,
          fetchFichub(
            transport,
            canonicalUrl,
            canonicalUrl: canonicalUrl,
            site: site,
            userAgent: fichubUserAgent,
          ),
        ),
      ));
    }

    final result = await _firstSuccess(
      contestants,
      race: raceSources,
      debugLog: debugLog,
    );
    onSource?.call(result.source);
    return result.value;
  }

  /// Fetches the full text of the fanfiction at [url], chapter by chapter.
  ///
  /// AO3 and SIYE are single-request (a full-work page and a print view).
  /// FanFiction.net needs one request per chapter, [chapterDelay] apart: the
  /// first page races the direct client against the proxy, and the rest of the
  /// story then continues on whichever client won. [isCancelled] stops that
  /// crawl between chapters.
  ///
  /// FicHub is not involved: it only returns finished EPUBs, never text.
  /// See [fetchMetadata] for the errors thrown and the meaning of [headers].
  ///
  /// With an [ffnSessionToken], FanFiction.net stories come from the app API
  /// and fall back to scraping on any failure except a rejected token, which
  /// throws [AuthRequiredError]. Scraping a story longer than the client's
  /// `ffnScrapeLimit` throws [ChapterLimitError].
  Future<FicContent> fetchContent(
    String url, {
    String? ao3SessionToken,
    String? ffnSessionToken,
    Map<String, String>? headers,
    Duration chapterDelay = const Duration(seconds: 1),
    bool Function() isCancelled = neverCancelled,
    void Function(FicSource source)? onSource,
    bool raceSources = true,
  }) async {
    final result = await _fetchContent(
      url,
      ao3SessionToken: ao3SessionToken,
      ffnSessionToken: ffnSessionToken,
      headers: headers,
      chapterDelay: chapterDelay,
      isCancelled: isCancelled,
      raceSources: raceSources,
    );
    onSource?.call(result.source);
    return result.value;
  }

  Future<_Sourced<FicContent>> _fetchContent(
    String url, {
    required String? ao3SessionToken,
    required String? ffnSessionToken,
    required Map<String, String>? headers,
    required Duration chapterDelay,
    required bool Function() isCancelled,
    required bool raceSources,
  }) async {
    final (:canonicalUrl, :site) = normalizeUrl(url);
    _validateAo3Token(site, ao3SessionToken);

    Future<_Sourced<T>> race<T>(Future<T> Function(Client) run) =>
        _firstSuccess(
          _transportContestants(site, run),
          race: raceSources,
          debugLog: debugLog,
        );

    switch (site) {
      case Site.ao3:
        return race(
          (client) => fetchAo3Content(
            client,
            canonicalUrl,
            sessionToken: ao3SessionToken,
          ),
        );
      case Site.siye:
        return race((client) => fetchSiyeContent(client, canonicalUrl));
      case Site.ffn:
        if (_usesFfnApp(site, ffnSessionToken)) {
          try {
            return await _from(
              FicSource.ffnApp,
              _ffnApi.downloadStory(
                canonicalUrl,
                sessionToken: ffnSessionToken!,
              ),
            );
          } on AuthRequiredError {
            rethrow;
          } on FicfetchException catch (e) {
            debugLog?.call(
              '[ficfetch] FFN app download failed ($e); falling back to scraping',
            );
          }
        }
        final firstPage = await race(
          (client) async => (
            client: client,
            html: await fetchFfnPage(client, canonicalUrl, headers: headers),
          ),
        );
        final first = firstPage.value;
        _throwIfOverScrapeLimit(first.html, canonicalUrl, ffnSessionToken);
        return _from(
          firstPage.source,
          fetchFfnContentFrom(
            first.client,
            canonicalUrl,
            first.html,
            headers: headers,
            chapterDelay: chapterDelay,
            isCancelled: isCancelled,
          ),
        );
    }
  }

  /// Downloads an EPUB for the fanfiction at [url].
  ///
  /// Races two contestants and returns the first success: ficfetch's own
  /// scrape-and-build ([fetchContent] then [buildEpub]), and the FicHub
  /// backend. On web where FicHub lacks CORS headers, FicHub requests route
  /// through [proxyClient] if provided. [coverImage] (PNG bytes) becomes the
  /// cover of whichever EPUB wins; a FicHub EPUB that already has a cover keeps
  /// its own. When FicHub wins, a still-running
  /// FanFiction.net crawl is cancelled before its next chapter request.
  ///
  /// Throws [UnsupportedUrlError] if the URL host is not recognized.
  /// Throws [FetchError] if the fetch or EPUB download fails, and
  /// [ChapterLimitError] or [AuthRequiredError] as described on [fetchContent].
  Future<FicEpub> downloadEpub(
    String url, {
    String? ao3SessionToken,
    String? ffnSessionToken,
    Map<String, String>? headers,
    String? fichubUserAgent,
    bool useFichub = true,
    Duration chapterDelay = const Duration(seconds: 1),
    Uint8List? coverImage,
    void Function(FicSource source)? onSource,
    bool raceSources = true,
  }) async {
    final (:canonicalUrl, :site) = normalizeUrl(url);
    _validateAo3Token(site, ao3SessionToken);

    final settled = Completer<void>();
    final transport = _proxyClient ?? _httpClient;
    final raced = _firstSuccess<FicEpub>(
      [
        (
          name: 'first-party EPUB',
          run: () async {
            final content = await _fetchContent(
              canonicalUrl,
              ao3SessionToken: ao3SessionToken,
              ffnSessionToken: ffnSessionToken,
              headers: headers,
              chapterDelay: chapterDelay,
              isCancelled: () => settled.isCompleted,
              raceSources: raceSources,
            );
            return (
              value: buildEpub(content.value, coverPng: coverImage),
              source: content.source,
            );
          },
        ),
        // Listed last for the same tie-break reason as in [fetchMetadata].
        if (useFichub)
          (
            name: 'FicHub EPUB',
            run: () async {
              final epub = await fetchFichubEpub(
                transport,
                canonicalUrl,
                canonicalUrl: canonicalUrl,
                site: site,
                userAgent: fichubUserAgent,
              );
              return (
                value: coverImage == null
                    ? epub
                    : FicEpub(
                        bytes: addEpubCover(epub.bytes, coverImage),
                        fileName: epub.fileName,
                        metadata: epub.metadata,
                      ),
                source: FicSource.fichub,
              );
            },
          ),
      ],
      race: raceSources,
      debugLog: debugLog,
    ).whenComplete(settled.complete);
    final result = await raced;
    onSource?.call(result.source);
    return result.value;
  }

  /// Authenticates with AO3 using credentials and returns the active [Ao3AuthSession].
  ///
  /// Tries the direct client first. If that fails with a [FetchError] (such as
  /// a Cloudflare challenge) and a proxy client was provided, retries once
  /// through the proxy. The attempts run in sequence rather than racing, so the
  /// credentials are never sent to two endpoints at once, and an
  /// [AuthFailedError] is never retried.
  Future<Ao3AuthSession> loginAo3({
    required String username,
    required String password,
    bool rememberMe = true,
  }) async {
    Future<Ao3AuthSession> login(Client client) => ao3.loginAo3(
      client,
      username: username,
      password: password,
      rememberMe: rememberMe,
    );

    final proxy = _proxyClient;
    try {
      return await login(_httpClient);
    } on FetchError catch (e) {
      if (proxy == null) rethrow;
      debugLog?.call(
        '[ficfetch] AO3 direct login failed ($e); retrying via proxy',
      );
      return login(proxy);
    }
  }

  /// Authenticates with FanFiction.net's app API and returns the
  /// `ffnSessionToken` for later calls.
  ///
  /// Throws [AuthFailedError] for bad credentials and [FetchError] when the
  /// app servers cannot be reached.
  Future<String> loginFfn({required String email, required String password}) =>
      _ffnApi.login(email, password);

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
  ///
  /// With [race] false, the contestants run one at a time in list order and
  /// the next starts only after the previous failed.
  static Future<_Sourced<T>> _firstSuccess<T>(
    List<_Contestant<T>> contestants, {
    required bool race,
    void Function(String message)? debugLog,
  }) async {
    if (contestants.isEmpty) {
      // Previously this returned a future that could never complete, leaving
      // the caller hanging forever rather than failing.
      throw StateError('_firstSuccess called with no contestants');
    }

    final completer = Completer<_Sourced<T>>();
    final clock = Stopwatch()..start();
    final failures = <({String name, Object error, StackTrace stack})>[];
    var pending = contestants.length;
    var next = 0;
    late final void Function() launchNext;

    void log(String message) => debugLog?.call('[ficfetch] $message');

    void record(String name, Object error, StackTrace stack) {
      failures.add((name: name, error: error, stack: stack));
      pending--;
      log(
        '$name failed after ${clock.elapsedMilliseconds}ms: '
        '${error.runtimeType}: $error',
      );
      if (completer.isCompleted) return;
      if (pending != 0) {
        if (!race) launchNext();
        return;
      }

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

    launchNext = () {
      final contestant = contestants[next++];
      final name = contestant.name;
      log('$name starting');

      // Started inside a try: a factory throwing synchronously used to abort
      // the whole race before the remaining contestants were launched, turning
      // one bad contestant into an instant failure for the caller.
      final Future<_Sourced<T>> attempt;
      try {
        attempt = contestant.run();
      } catch (error, stack) {
        record(name, error, stack);
        return;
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
    };

    if (race) {
      while (next < contestants.length) {
        launchNext();
      }
    } else {
      launchNext();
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
  /// outrank a generic fetch failure. A [FetchError.declined] answer ranks
  /// last: it says nothing about why the story's own site failed, which is
  /// the reason a caller can act on.
  static int _rank(Object error) => switch (error) {
    FetchError(declined: true) => 2,
    FetchError() => 1,
    _ => 0,
  };

  /// One contestant per transport that should race to run [run].
  ///
  /// Racing is skipped for SIYE, which has no anti-bot protection: firing the
  /// direct client alongside the proxy would add a second request that can
  /// only lose, since on web the direct one is doomed by CORS anyway. The
  /// proxy *replaces* the direct client rather than joining it.
  List<_Contestant<T>> _transportContestants<T>(
    Site site,
    Future<T> Function(Client client) run, {
    bool Function(FicSource source) asks = _asksAll,
  }) {
    Future<_Sourced<T>> on(Client client) => _from(
      identical(client, _httpClient) ? FicSource.direct : FicSource.proxy,
      run(client),
    );
    final proxy = asks(FicSource.proxy) ? _proxyClient : null;
    if (site == Site.siye && proxy != null) {
      return [(name: 'proxy (SIYE)', run: () => on(proxy))];
    }
    return [
      if (asks(FicSource.direct)) (name: 'direct', run: () => on(_httpClient)),
      if (proxy != null) (name: 'proxy', run: () => on(proxy)),
    ];
  }

  static bool _asksAll(FicSource _) => true;

  void _throwIfOverScrapeLimit(
    String firstPageHtml,
    String canonicalUrl,
    String? ffnSessionToken,
  ) {
    final limit = _ffnScrapeLimit;
    if (limit == null) return;
    final chapters = parseFfn(firstPageHtml, canonicalUrl).chapterCount ?? 1;
    if (chapters <= limit) return;
    final story = 'This FanFiction.net story has $chapters chapters';
    throw ChapterLimitError(
      ffnSessionToken == null
          ? '$story. Stories longer than $limit chapters need a FanFiction.net '
                'login.'
          : '$story, and the FanFiction.net app connection is unavailable. '
                'Without it, downloads are limited to $limit chapters.',
    );
  }

  static bool _usesFfnApp(Site site, String? token) =>
      site == Site.ffn && token != null;

  static void _validateAo3Token(Site site, String? token) {
    if (site == Site.ao3 && token != null && !validateSessionToken(token)) {
      throw UnsupportedUrlError('Invalid AO3 session token');
    }
  }

  /// Routes a URL to the correct scraper using the given [client].
  Future<FicMetadata> _dispatch(
    Client client,
    String url,
    String? sessionToken,
    Map<String, String>? headers,
  ) async {
    final (:canonicalUrl, :site) = normalizeUrl(url);

    _validateAo3Token(site, sessionToken);

    return switch (site) {
      Site.ao3 => fetchAo3(client, canonicalUrl, sessionToken: sessionToken),
      Site.ffn => fetchFfn(client, canonicalUrl, headers: headers),
      Site.siye => fetchSiye(client, canonicalUrl),
    };
  }
}
