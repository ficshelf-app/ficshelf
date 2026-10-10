# Anti-bot handling: Cloudflare and FanFiction.net

> Rewritten 2026-10-03. The previous version of this file recorded a decision
> to use **CloakBrowser**, which was never implemented — the shipped code uses
> `curl_impersonate_dart`. The findings below are measured, not planned.

## TL;DR

- Whether a request is blocked tracks its **TLS fingerprint** far more than
  its headers. Stock `curl` is challenged; `dart:io` is not.
- Cloudflare serves the **same challenge page with HTTP 403, 503, and 200**.
  Detecting blocks by status code alone is therefore unsound.
- Challenges must be reported as `FetchError`, never `StoryNotFoundError`.
  A caller that trusts "not found" will cache away a story that still exists.
- **`curl_impersonate_dart` does not impersonate anything on desktop.** It
  silently falls back to plain `package:http`. See the warning below.

## `curl_impersonate_dart` is inert on desktop — measure before trusting it

This is the most important operational caveat, and it invalidated an earlier
version of this document.

`CurlImpersonateClient`'s constructor force-initialises the FFI bindings and
catches *any* failure:

```dart
try {
  LibCurl.instance;   // throws UnsupportedError off iOS/Android
} catch (_) {
  _useFallback = true;
  _fallbackClient = http.Client();   // plain package:http
}
```

On Linux/macOS/Windows the native library cannot load, so every request goes
out through a plain `package:http` client with **no impersonation and no
error**. Verified 2026-10-03 against `tls.browserleaks.com/json`:

```text
via CurlImpersonateClient:  user_agent = "Dart/3.13 (dart:io)"
                            ja4        = t13d171000_...
via stock curl:             user_agent = "curl/8.18.0"
                            ja4        = t13d3513h2_...
```

The `chromeAndroid` profile we pass has **no effect on this platform**.
`CurlImpersonateClient.isNative` reports whether impersonation is actually
active; `bin/ficfetch.dart` and `bin/server.dart` now warn on stderr when it
is false.

Consequence: an earlier draft of this file concluded that
"`curl_impersonate_dart` works because it reproduces a real browser's TLS
fingerprint". That was wrong. On this machine it was just `dart:io` again.
The real observation is narrower: **stock curl is blocked, `dart:io` is not.**

Impersonation only happens on iOS and Android, where the native library
exists. Treat any desktop result as evidence about `dart:io`, not about
impersonation.

## What Cloudflare actually blocks

`www.fanfiction.net` sits behind Cloudflare. A blocked request returns the
`Just a moment...` interstitial (~5.7 KB, see `test/fixtures/ffn_cloudflare_*.html`).

Measured on 2026-10-03 against `/s/13361948/1/Genius-Fratris`, varying only the
HTTP client and headers:

| Client | Headers | Result |
|---|---|---|
| `curl` | none | 403 |
| `curl` | Chrome UA | 403 |
| `curl` | **the full `_headers` set from `ffn.dart`** | 403 |
| Dart `IOClient` | full set | 200 (10/10) |
| `CurlImpersonateClient` (`chromeAndroid`) | full set | 200 (10/10) — **but see above: this is the same `dart:io` path** |

The header set is identical between the failing and succeeding `curl` rows.
Stock curl is blocked regardless of headers, which points at the TLS
fingerprint (`t13d3513h2`) rather than the request headers.

Whether a given IP is challenged at all is reputation-based and varies. A URL
that works from one network can fail from another.

## Detection: match the body, not the status

Cloudflare returns the interstitial with **403, 503, or 200** depending on the
site's configuration. The original implementation only inspected 403/503:

```dart
if (response.statusCode != 403 && response.statusCode != 503) return false;
```

So a 200-status challenge was not recognised as a block, was not retried, and
fell through to the parser — which threw
`StoryNotFoundError: profile_top not found`, **byte-identical to the error for
a genuinely deleted story**. Detection is now body-based via
`looksLikeChallenge(body)` in `lib/src/scrapers/common.dart`.

### Do not use `challenge-platform` as a marker

Cloudflare injects its `challenge-platform` script bundle into **every page it
serves, including successful story pages**. Verified: it is present in the
FFN, AO3, and SIYE success fixtures.

This matters historically — `challenge-platform` was in the original marker
list, which meant any genuine 403 from a Cloudflare-fronted site (for example
the AO3 login wall) was misclassified as a Cloudflare block and retried.
Current markers are verified against every fixture in `test/fixtures/`.

## Retry policy

Only **HTTP 429** is retried. A 429 is a real rate limit: backing off and
asking again is the correct response.

A Cloudflare JS challenge is deliberately **not** retried. Replaying an
identical request cannot clear a challenge, so a retry loop just burns about
eight seconds across four requests and hammers the origin — which can deepen
the block. Failing fast lets a proxy fallback win the race instead.

Classification and retry are kept separate on purpose:

| Concern | Function | Behaviour |
|---|---|---|
| Classify a challenge | `looksLikeChallenge`, `isCloudflareBlock` | status **and** body |
| Decide to retry | `isRetryableResponse`, `isRateLimited` | 429 only |

Every attempt is bounded by `defaultRequestTimeout` (20s) and every delay is
capped by `maxDelay` (30s), so neither a hung connection nor a hostile
`Retry-After: 3600` can stall a caller. `shouldRetry` lets a caller override
the policy if a site needs different behaviour.

## Error typing

`parseFfn` distinguishes three cases that all produce a page with no story
markup:

| Body | Thrown | Meaning |
|---|---|---|
| Cloudflare challenge | `FetchError` | blocked; the story exists |
| FFN page shell, no `#profile_top` | `StoryNotFoundError` | deleted / unknown id |
| Anything else | `ParseError` | unrecognised page |

FFN serves its standard page shell (title `FanFiction`, ~19 KB) with **HTTP
200** for unknown story ids, so `StoryNotFoundError` is a real, distinct
outcome — not a catch-all.

The CLI maps these to exit codes 1 (`fetch_error`), 3 (`not_found`), and
5 (`parse_error`).

## Setting `User-Agent`

`_headers` in `ffn.dart` deliberately omits `User-Agent`. The rule depends on
whether impersonation is actually running:

**When impersonation is active** (`CurlImpersonateClient.isNative == true`,
i.e. iOS/Android), the client supplies a User-Agent from its profile and that
value has to agree with the TLS fingerprint — curl-impersonate injects both
together. Hardcoding one overrides the impersonated value and desyncs the
pair, which is itself a strong bot signal. Do not set it.

**When impersonation is inactive** (desktop — see the fallback section above),
nothing supplies a User-Agent and requests go out as `Dart/x.y (dart:io)`,
which advertises automation. This is exactly when to opt in, via
`ffnDesktopUserAgent` (matching the `chromeAndroid` profile the CLI and server
use) passed through the `headers` argument of `fetchMetadata`.

```dart
final curl = CurlImpersonateClient(
  defaultImpersonate: BrowserProfile.chromeAndroid,
);
final client = FicfetchClient(
  curl,
  // Only when the native library is unavailable; omit on iOS/Android.
  headers: curl.isNative ? null : {'user-agent': ffnDesktopUserAgent},
);
```

A plain `IOClient` is in the same position as the desktop fallback — it never
sets a browser User-Agent — so it should always pass one.

On web the escape hatch is a no-op, correctly so: browsers forbid
JavaScript from setting `User-Agent`, so `FicfetchProxyClient` forwards only
`accept` and `accept-language` and lets the proxy server generate the rest
from its impersonation profile.

## Racing two clients

When a proxy client is supplied, the direct client and the proxy race. If
both fail, the error reported is the **most specific** one rather than
whichever arrived first: `StoryNotFoundError` / `ParseError` /
`AuthRequiredError` outrank a transient `FetchError`. Otherwise a fast,
unhelpful "blocked" error would mask the real reason a fetch failed and send
callers into a pointless retry loop.

## Still open

- **No `site`-aware header defaults for AO3/SIYE.** The `headers` escape
  hatch is deliberately plumbed to FFN only; passing headers for an AO3 or
  SIYE URL is currently ignored. AO3 was left alone because merging caller
  headers there could clobber the computed `_otwarchive_session` cookie.
- **`_siteShellMarker`** is FFN's site tagline. If FFN changes it, deleted
  stories degrade from `StoryNotFoundError` to `ParseError` — the safe
  direction, but still a string dependency.

## Reproducing

```bash
# Should be 403 with a "Just a moment..." body — headers do not change this.
curl -s -o /tmp/ffn.html -w '%{http_code}\n' \
  -H 'Accept: text/html,application/xhtml+xml' \
  -H 'Referer: https://www.fanfiction.net/' \
  https://www.fanfiction.net/s/13361948/1/Genius-Fratris

# Confirms Dart's TLS fingerprint passes from the same host, and warns that
# impersonation is inactive on this platform.
dart run bin/ficfetch.dart https://www.fanfiction.net/s/13361948/1/Genius-Fratris
```

The disagreement between those two is the whole story: same URL, same
network, different TLS stack, different verdict.

## `curl_impersonate_dart` dependency

Pinned by commit SHA to `2e3a5f9` (v0.2.0 — upstream libcurl-impersonate
v1.5.6 → v2.2.3 sync, plus `FingerprintOverrides`). See the comment in
`pubspec.yaml` for how to upgrade.

The package is not on pub.dev and has no git tags, so there is no version to
require. Pinning the SHA rather than `main` is deliberate: an unpinned git
dependency silently picks up upstream commits, and each one can change the
browser fingerprint these requests depend on.

Migration notes for this consumer:

- **`BrowserProfile.chrome` now resolves to `chrome150`, not `chrome146`.**
  Not applicable here — we use the explicit `BrowserProfile.chromeAndroid`
  constant (= `chrome131_android`), which was unaffected.
- **Unknown profile names now throw** rather than silently proceeding
  unimpersonated. Not applicable here — we pass a constant, never a
  hand-typed or remotely-sourced profile string.
- **iOS deployment target moved 11.0 → 13.0.** Only relevant to a Flutter
  app consuming this package (e.g. FicShelf): its `ios/Podfile` must be
  `platform :ios, '13.0'` or higher or the link fails.
- **Binary size grew**: `libcurl-impersonate.so` +20% (16.5 → 19.8 MB per
  Android ABI), the iOS xcframework +23% (28.6 → 35.1 MB). Android ships two
  ABIs by default.
- **`FingerprintOverrides` is available but deliberately unused.** The
  package's own guidance is that a fingerprint is scored as a whole, so
  overriding one attribute tends to make detection *easier*; change profile
  first and override only against a capture. ficfetch has no capture, so it
  overrides nothing. See `docs/fingerprint-tuning.md` in the package.

### Not yet verified on a real device

The package's native FFI path has never been executed by its test suite, and
neither has it here — every result in this document is from the desktop
fallback. The first real execution will be on iOS or Android. Validate with
one request to `tls.browserleaks.com/json` and confirm the reported
`user_agent` is a browser, not `Dart/x.y (dart:io)`.
