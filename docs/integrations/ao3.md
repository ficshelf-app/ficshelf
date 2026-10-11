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
  - If response is `200 OK` (re-rendered login form) or invalid credentials, inspect flash error messages (`div.flash.error`) and throw `AuthFailedError`.

### 3. Token Storage & Silent Renewal
- Handled in [`Settings`](../../lib/core/utils/settings.dart) and [`MetadataService`](../../lib/services/metadata_service.dart):
  - Password and username stored securely in `FlutterSecureStorage` (`SecureSettingsStore`).
  - Active session token cached in memory/storage for immediate request reuse.
  - If a restricted work fetch throws `AuthRequiredError` (indicating expired session or remote invalidation), `MetadataService.renewAo3Session()` automatically logs in using stored credentials, caches the fresh token, and retries the fetch transparently.

## Cloudflare & Bot Protection
- AO3 applies bot challenge gates on automated clients without standard browser headers.
- CLI and proxy server use `curl-impersonate` (`chrome120` profile) to pass Cloudflare and WAF TLS fingerprinting checks.
