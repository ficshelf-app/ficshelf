# FanFiction.net bot-bypass research

## Problem

FanFiction.net is behind Cloudflare. A naive `curl` / `requests` call returns a
`Just a moment...` challenge page (HTTP 200 with a JS challenge) instead of
the story content.

## Projects reviewed

| Project | Language | Approach | Notes |
|---------|----------|----------|-------|
| [FanFicFare](https://github.com/JimmXinu/FanFicFare) | Python | Adapter-based scraper; supports `flaresolverr`, browser cache, and login | Mature, robust parsing logic for FFN, AO3, SIYE |
| [ffn_scraper](https://github.com/obaidregens/ffn_scraper) | Python | Bulk FFN scraper | Recent but small |
| [cloudscraper](https://github.com/VeNoMouS/cloudscraper) | Python | Cloudflare IUAM / JS challenge solver | Used to work well; Cloudflare updates can break it |
| [curl_cffi](https://github.com/lexiforest/curl_cffi) | Python | Impersonates browser TLS/HTTP2/JA3 fingerprints | Works for AO3 and sometimes FFN; lightweight |
| [CloakBrowser](https://github.com/CloakHQ/CloakBrowser) | Python/JS | Patched Chromium binary with source-level fingerprint patches + Playwright/Puppeteer API | Passes Cloudflare Turnstile, reCAPTCHA v3 0.9, FingerprintJS |

## Decision

Per the user's request, the implementation will use **CloakBrowser** (with
Playwright) as the primary anti-bot fetcher for FanFiction.net. The planned
integration is a thin wrapper around `cloakbrowser.launch_async()` that loads
the normalized FFN URL and returns the rendered page HTML for the parser.

CloakBrowser is distributed as `pip install cloakbrowser`; the first launch
downloads a ~200 MB patched Chromium binary. Optional Pro binaries require a
`CLOAKBROWSER_LICENSE_KEY` env var; the free v146 binary is sufficient to start.

## Fallback / other sites

- **AO3**: works with a normal browser-fingerprint HTTP client (`curl_cffi`,
  `httpx` with proper headers). It will still go through the same fetcher
  abstraction so the code path is uniform.
- **SIYE**: no anti-bot protection observed; normal HTTP fetch works.

## Risks

- CloakBrowser's free binary can become stale as detection systems change.
  Pro subscription or periodic updates may be needed for long-term reliability.
- Headless browser fetches are slower and heavier than HTTP requests. The API
  should keep FFN fetches isolated and consider short timeouts.
