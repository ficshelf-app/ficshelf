# FanFiction.Net Integration & Authentication Spec

Documentation for FicShelf's FanFiction.Net (FFN) download and authentication pipeline across [`packages/ficfetch`](../../packages/ficfetch) and [`MetadataService`](../../lib/services/metadata_service.dart).

---

## 1. Architecture

FicShelf retrieves FanFiction.Net fanfiction metadata and EPUB downloads using a tiered strategy:
* **Primary (Direct App API):** Direct connection to FanFiction.Net's official backend cluster (`v3.geolb.com:443`) via raw TCP, RSA-4096 OAEP key exchange, AES-256-GCM framing, and HTTP/2 multiplexing. This **completely bypasses Cloudflare** and downloads entire multi-chapter stories in a single binary stream. On web, the proxy's `POST /ffn/api` endpoint opens the tunnel instead (see §2.3).
* **Fallback (Web Scraping / FicHub):** If no user session token is configured or the app backend is unreachable. The app sets `FicfetchClient.ffnScrapeLimit` to `ffnScrapeChapterLimit` (15), so scraping longer stories throws `ChapterLimitException` unless FicHub can serve them (EPUB downloads only). The library default is no limit, so the CLI and server are unaffected:
  * Direct scraping via `IOClient` with browser headers.
  * FicHub API racing contestant.
  * Desktop/native proxy with `curl-impersonate` to pass Cloudflare Turnstile if available.

Detailed protocol specifications for the app tunnel are in [`packages/ficfetch/docs/specs/ffn_app_api.md`](../../packages/ficfetch/docs/specs/ffn_app_api.md).

---

## 2. Authentication Pipeline (`loginFfn`)

All data endpoints on the app API backend (`/api/*`) require an active session token header: `x-tokenV1: <token>`.

### 2.1 Credential Login Flow (`/apn/login/v3`)
1. **Connect:** Open encrypted tunnel to `v3.geolb.com:443`.
2. **Submit Credentials:**
   * **Endpoint:** `POST /apn/login/v3`
   * **Payload (Multipart Form):**
     * `email`: User email address
     * `password`: User password
     * `uuid`: Device UUID
     * `platform`: `"android"`
     * `needcaptcha`: `"0"`
     * `captcha`: `"captchaInput"`
3. **Parse Session:**
   * Server returns `{"Code": 0, "Data": "<JSON_STRING>"}` (with `x-error-code: 1`; the envelope's `Code` is authoritative). A failed login returns a non-zero `Code` and `Data: "Login error"`.
   * Parse `Data` into `{"UserId", "TokenId", "UserName", "ImageId"}` and keep `TokenId` (verified live).

### 2.2 Web OAuth Deep-Link Decryption (`potato_logic`) — not implemented
For users authenticating via Google/Apple sign-in on web:
* Intercept `fanfiction://www.fanfiction.net/potato_logic?b=<BASE64_PAYLOAD>`.
* Decrypt parameter `b` with AES-128-CBC using static keys:
  * Key: `"TurtleMonkey3647"`
  * IV: `"MonkeyTurtle*8^%"`
* Extract `tokenId` from decrypted session JSON.

### 2.3 Token Storage & Silent Renewal
Handled in [`Settings`](../../lib/core/utils/settings.dart) and [`MetadataService`](../../lib/services/metadata_service.dart):
* User credentials and active `x-tokenV1` are stored securely in `FlutterSecureStorage` (`SecureSettingsStore`).
* Active session token is attached to all `/api/*` requests in `FfnApiClient`.
* **Silent Renewal:** If an API request returns `x-error-code: 2` (Auth Error), `MetadataService` automatically triggers re-authentication using stored credentials and retries once. If renewal fails, the call falls back to anonymous scraping/FicHub instead of erroring.
* **Platforms:** The tunnel needs raw TCP sockets, so web cannot open it. There `FfnApiClient.viaProxy` posts `{path, fields, token}` to the proxy's `POST /ffn/api`, which runs the same request through `FfnTransport` and returns the raw body with `x-error-code`. The proxy only relays `/apn/login/v3`, `/api/story/info` and `/api/story/download/v2`, and it sees the FFN password and session token in transit, as it does for AO3 login. Parsing and error mapping stay in `FfnApiClient`.
* **Account types:** Only email + password accounts can log in. Google/Apple sign-ups must set a password on FanFiction.net first.

---

## 3. Story Download Lifecycle (`POST /api/story/download/v2`)

Unlike web scraping which requires fetching chapters one-by-one with 1-second delays:
1. `FfnApiClient` issues a single `POST /api/story/download/v2` with `{"StoryId": <id>, "ContentHash": []}`.
2. Server responds with:
   * 4-byte LE length + UTF-8 JSON header (`{"Story": {...}, "Title": [...]}`).
   * 4-byte LE chapter count.
   * That many records of 8-byte hash + 4-byte length + HTML chapter text.
3. `FfnDownload.parse` decodes the body and converts it to `FicContent`. Metadata alone is a cheap `GET /api/story/info?id=`.
4. `FicfetchClient.fetchContent` tries this first when a token is present and falls back to scraping on any non-auth failure.
4. `EpubBuilder` packs the metadata and chapters into an offline `.epub` file.
