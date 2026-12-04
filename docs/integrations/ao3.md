# AO3 Integration & Authentication Spec

Documentation for FicShelf's AO3 authentication and metadata pipeline across [`packages/ficfetch`](../../packages/ficfetch) and [`MetadataService`](../../lib/services/metadata_service.dart).

## Architecture

FicShelf retrieves AO3 fanfiction metadata and EPUB downloads via `ficfetch`:
- **Native (iOS/Android/Desktop):** Direct scraping with `IOClient`.
- **Web:** Proxied through `ficfetch-server` to circumvent browser CORS restrictions.
- **Restricted Works:** Many AO3 works require authentication. These require an authenticated `_otwarchive_session` cookie.

## Authentication Pipeline (`loginAo3`)

Detailed in [`packages/ficfetch/docs/specs/ao3.md`](../../packages/ficfetch/docs/specs/ao3.md).

### 1. Fetch Login Form & CSRF Token
- **Endpoint:** `GET https://archiveofourown.org/users/login`
- **Headers:** `Cookie: accepted_tos=20241119`
- **Extraction:**
  - Parse Rails CSRF authenticity token from `input[name="authenticity_token"]` or `meta[name="csrf-token"]`.
  - Capture initial `_otwarchive_session` cookie from `Set-Cookie` header.

### 2. Submit Credentials
- **Endpoint:** `POST https://archiveofourown.org/users/login`
- **Headers:** Include initial `_otwarchive_session` cookie.
- **Form Data:**
  - `authenticity_token`: extracted CSRF token
  - `user[login]`: username or email
  - `user[password]`: password
  - `user[remember_me]`: `1` (ensures 14-day persistent cookie)
  - `commit`: `Log In`
- **Handling Redirect (HTTP 302):**
  - Intercept the 302 response without auto-following redirects.
  - Extract the authenticated `_otwarchive_session` cookie from `Set-Cookie`.
  - Extract canonical username from redirect `Location` header (`/users/<username>`).
- **Error Handling:**
  - If response is `200 OK` (re-rendered login form) or invalid credentials, inspect flash error messages (`div.flash.error`) and throw `AuthFailedException`.

### 3. Token Storage & Silent Renewal
- Handled in [`Settings`](../../lib/core/utils/settings.dart) and [`MetadataService`](../../lib/services/metadata_service.dart):
  - Password and username stored securely in `FlutterSecureStorage` (`SecureSettingsStore`).
  - Active session token cached in memory/storage for immediate request reuse.
  - If a restricted work fetch throws `AuthRequiredException` (indicating expired session or remote invalidation), `MetadataService.renewAo3Session()` automatically logs in using stored credentials, caches the fresh token, and retries the fetch transparently.

## Outages and Refusals (HTTP 418)

When AO3 is down or blocking automated clients, a page fetch fails with a `FetchException` carrying `statusCode` and `site` (see [`packages/ficfetch/README.md`](../../packages/ficfetch/README.md#exceptions)). AO3 answered **418** throughout its outage from 2026-10-29. The outage had ended by 2026-11-15, but since the breach AO3 tolerates automated access even less than before. Keep automated requests few and serial, and treat a 418 as a signal to stop rather than retry.

The Add Fic screen ([`fetch_failure_message.dart`](../../lib/core/utils/fetch_failure_message.dart)) turns this into an inline message under the URL field instead of a snackbar:

| Failure | Message |
|---------|---------|
| AO3, 418 | "AO3 is down or blocking requests (418). Your link is fine. Check otwstatus.org for AO3's status…" |
| Any site, 403, 503 or 52x (and other 418s) | "{site} is refusing requests (N). This usually means maintenance or bot protection, not a bad link…" |
| Any site, 429 | "{site} is rate limiting requests (429). Wait a few minutes…" |
| FicHub declines the fic (`err -7`) | "FicHub won't serve this fic. Authors can opt out of it, and it currently doesn't serve AO3 works…" |
| No status (timeout, no connection) | "Couldn't fetch details. Check your connection…" |

The message is cleared as soon as the URL is edited or a new fetch starts. When several sources fail together, a real AO3 refusal is reported ahead of FicHub's "declined" answer, because it is the one the user can act on.

## Summaries

AO3 summaries keep their paragraph breaks: `<p>` becomes a blank line and `<br>` a newline. Fics saved before this was fixed keep their old, run-together text until they are fetched again.

## Cloudflare & Bot Protection
- AO3 applies bot challenge gates on automated clients without standard browser headers.
- CLI and proxy server use `curl-impersonate` (`chrome120` profile) to pass Cloudflare and WAF TLS fingerprinting checks.
