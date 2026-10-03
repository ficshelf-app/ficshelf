# Anti-bot handling: Cloudflare and FanFiction.net

> Rewritten 2026-10-03. The previous version of this file recorded a decision
> to use **CloakBrowser**, which was never implemented — the shipped code uses
> `curl_impersonate_dart`. The findings below are measured, not planned.

## TL;DR

- The block is decided by **TLS fingerprint**, not headers. Headers alone
  never fix it.
- Cloudflare serves the **same challenge page with HTTP 403, 503, and 200**.
  Detecting blocks by status code alone is therefore unsound.
- Challenges must be reported as `FetchError`, never `StoryNotFoundError`.
  A caller that trusts "not found" will cache away a story that still exists.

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
| Dart `IOClient` (BoringSSL) | full set | 200 (10/10) |
| `CurlImpersonateClient` (`chromeAndroid`) | full set | 200 (10/10) |

The header set is identical between the failing and succeeding `curl` rows.
**The deciding factor is the TLS/JA3 fingerprint**, so no amount of header
tuning will make a plain `curl` work. `curl_impersonate_dart` works because it
reproduces a real browser's TLS and HTTP/2 fingerprint.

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

## Do not set User-Agent manually

`_headers` in `ffn.dart` deliberately omits `User-Agent`.

A TLS-impersonating client (`CurlImpersonateClient`, or `bin/server.dart`)
supplies a User-Agent from its impersonation profile, and that value has to
agree with the TLS fingerprint — curl-impersonate injects both together.
Hardcoding a User-Agent overrides the impersonated one and desyncs the pair,
which is itself a strong bot signal and could break the path that currently
works reliably.

A plain `IOClient` does send `Dart/x.y (dart:io)`. Callers on a plain client
can opt in via `ffnDesktopUserAgent` (matching the `chromeAndroid` profile
the CLI and server use) passed through the `headers` argument of
`fetchMetadata`. Callers using an impersonating client should not.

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

# Confirms Dart's BoringSSL fingerprint passes from the same host.
dart run bin/ficfetch.dart https://www.fanfiction.net/s/13361948/1/Genius-Fratris
```

The disagreement between those two is the whole story: same URL, same
network, different TLS stack, different verdict.
