# FanFiction.Net Official App Protocol Specification & Reverse Engineering Findings

Technical documentation of the FanFiction.Net Android application network protocol, cryptographic tunnel, session authentication, and binary story download payload. Reverse-engineered from official Android APK (v66.5, build dbdae8198b, version code 918).

---

## 1. /i-have-adhd TL;DR

* **What is it?** The official FanFiction.Net Android app completely bypasses Cloudflare by opening a raw TCP connection on port 443 to `v3.geolb.com`, establishing an encrypted tunnel using RSA-4096 OAEP and AES-256-GCM, and multiplexing standard HTTP/2 streams inside.
* **Why do we care?** Web scraping FanFiction.Net hits aggressive Cloudflare Turnstile/403 blocks and requires slow 1-second delays between individual chapters. The app protocol downloads an **entire multi-chapter story in a single binary stream in milliseconds**.
* **Is auth required?** Yes. All `/api/*` endpoints (story downloads, chapter text, story info) require the header `x-tokenV1: <token>`. Without it, the server returns HTTP 200 with `x-error-code: 2` ("Auth Error") and 0 bytes.
* **How do we get a token?** 
  1. Call `/apn/login/v3` inside the tunnel with user credentials to obtain a session token.
  2. Or decrypt the web OAuth deep-link (`fanfiction://www.fanfiction.net/potato_logic?b=...`) using static AES-128-CBC keys (`MonkeyTurtle*8^%` / `TurtleMonkey3647`).
  3. Or let the user supply their extracted `x-tokenV1` token.
* **What is the download format?** `POST /api/story/download/v2` streams a 4-byte LE length, UTF-8 JSON story metadata (`NeedDownloadStory`), followed by consecutive chunks of (8-byte LE hash + 4-byte LE length + UTF-8 HTML chapter text).

---

## 2. Network Architecture & Server Infrastructure

The Android app routes all modern API traffic through a custom backend cluster bypassing Cloudflare edge proxies:

* **Primary Host:** `v3.geolb.com:443`
* **Fallback Hosts:** `v3d.geolb.com:443`, `69.67.149.83:443`
* **Backend Software:** Go HTTP/2 server (`x-node: go-api-next`)
* **Transport Stack:**
  1. **Layer 4:** Raw TCP connection to port 443 (NOT standard TLS; attempting TLS handshake fails or hangs).
  2. **Layer 5 Handshake:** Client-initiated RSA-4096 OAEP key exchange.
  3. **Layer 6 Framing:** Symmetric AES-256-GCM record framing with optional Zstandard compression.
  4. **Layer 7 Multiplexing:** Standard HTTP/2 protocol framed inside decrypted GCM payloads.

```
+-------------------------------------------------------------+
|              HTTP/2 Multiplexed Requests                    |
|   (HEADERS, DATA, SETTINGS, RST_STREAM, PING, WINDOW_UPDATE)|
+-------------------------------------------------------------+
|              AES-256-GCM + Zstandard Framing                |
|   [12B IV] [1B Flags] [3B Length] [Ciphertext] [16B Tag]    |
+-------------------------------------------------------------+
|              RSA-4096 OAEP Handshake Initiation             |
|   [4B Magic (0x02)] [512B RSA-OAEP Encrypted AES-256 Key]   |
+-------------------------------------------------------------+
|              Raw TCP Socket (v3.geolb.com:443)              |
+-------------------------------------------------------------+
```

---

## 3. Cryptographic Handshake & Packet Framing

### 3.1 RSA-4096 OAEP Handshake

On connecting TCP socket, client generates a cryptographically secure random 32-byte (256-bit) AES key. Client encrypts this key using RSA-4096 OAEP:

* **Public Exponent ($e$):** `65537` (`0x10001`)
* **Modulus ($n$):** 4096 bits (512 bytes), extracted from class `C7/f0.java`:
  ```
  c60470d8fe0f67710989eaf48853de15d3d2eadeffe159aa47e6d2a096c079ec
  633291fe7cf6160e29407aea4d928e4cc64595af2ec381b6ce8be476410cbe50
  2e019b688765e3b0e09776474670827b7387369188e4ac0d0a0191a9dcce7587
  2d8bda54d428226316777661541acde9e0f5dd5ccc0ffe97d5561f909b6f43b8
  59f8d1723f680bff9744935b81ca41d8d55854859a2118e6d555b27cccd8f9d8
  6d63eca521d19d1f1b1485efc07b2b76ef0ef7d2133ac043f5798a313b475df4
  9fcf031c468b21db5b4806f2785e01056046e600dfb3f25b87f16c76dc35239e
  dd90823edb7fc9d9304e19e61c9b07025b2b7d4c67e7946297c0564b525bf02f
  009cc98927b6d7a4bab33494ae29e8c08ddb115cce1b778808957c8e1a28a81f
  3249bd042d5ccf698623cdf2c7bb83012e3900ab0c2e5c403df14e1844d5e096
  63b2898d5fe067ef2c1c1ead9851c8bf2a9e24c72160e0ca8c82369f1a27848f
  316d285b55402f6b13364c5347f06b94025eb7fa2412af32fdffd6651afe1fc9
  52cad242605290c27fe2a887cbf1b9bf2e0d114c5310c48ed44268db510bf494
  7d043f445c619b7244fea2c95839dc0f2b6d41b6f36be73b101d9271a5ed8f3c
  36f8144a66bc31a70f179d481e7c6cd2eb22bbc3637e30749d445e583ef752dc
  4233bd27a6d919d908f88ed4de8b0ad63ed6cd6699332ad18531adcaa0a2aa91
  ```
* **Padding:** PKCS#1 v2.1 RSA-OAEP:
  * Hash Function: SHA-256 ($hLen = 32$)
  * Mask Generation Function: MGF1 with SHA-256
  * Label / Parameter: Empty byte array `[]`
* **Handshake Wire Format (516 bytes sent immediately over TCP):**
  * Bytes 0..3: Handshake magic / version: `[0x02, 0x00, 0x00, 0x00]`
  * Bytes 4..515: 512-byte RSA-4096 OAEP encrypted AES session key.

### 3.2 AES-256-GCM Packet Framing

Once handshake is transmitted, all incoming and outgoing TCP bytes adhere to a 16-byte envelope framing:

```
+--------------------+----------------+--------------------+----------------------------+
|  IV (12 bytes)     | Flags (1 byte) | Length (3 bytes BE)| Ciphertext + Tag (N bytes) |
|  [0..11]           | [12]           | [13..15]           | [16 .. 16 + Length - 1]    |
+--------------------+----------------+--------------------+----------------------------+
```

1. **IV (Bytes 0..11):** 12-byte unique random nonce generated per frame.
2. **Flags (Byte 12):**
   * `0x00`: Plain plaintext inside.
   * `0x02`: Payload is compressed using Zstandard (`ZstdDecoder`).
3. **Length (Bytes 13..15):** Big-Endian 24-bit unsigned integer representing the byte length of `Ciphertext + 16-byte Tag`.
4. **Ciphertext & Auth Tag (Bytes 16..):** AES-256-GCM ciphertext followed by the 16-byte GCM authentication tag ($tagLen = 128$ bits). Additional authenticated data (AAD) is empty (`[]`).

---

## 4. HTTP/2 Over Encrypted Tunnel

After decrypting and deframing packets, the raw bytes represent pure HTTP/2 frames:
* Connection begins with standard client preface: `PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n`.
* Server sends `SETTINGS` frame. Client replies with `SETTINGS` ACK.
* Multiple HTTP requests and downloads are multiplexed simultaneously over stream IDs (1, 3, 5, ...).

### HTTP/2 Pseudo-Headers for Requests:
* `:method`: `GET` or `POST`
* `:scheme`: `https`
* `:path`: `<endpoint_path>` (e.g. `/api/story/download/v2`)
* `content-type`: `multipart/form-data; boundary=...` (for POST endpoints)
* `x-tokenV1`: `<session_token>` (required for all `/api/` endpoints)

---

## 5. Authentication & Session Management

### 5.1 Subsystem Separation
The Go backend strictly partitions endpoints into two categories:
* **/apn/**: Account and push notification endpoints (`/apn/login/v3`, `/apn/register/v2`, `/apn/captcha`). Accessible **without** a session token.
* **/api/**: Core data endpoints (`/api/story/download/v2`, `/api/story/info`, `/api/story/chapter/text/...`). Require valid `x-tokenV1`.

### 5.2 Server Error Codes (`p128m4/k.java`)
Responses return HTTP 200 with an `x-error-code` header. **Verified live:** the header alone does not signal success or failure.
* `x-error-code: 2`: **Auth Error**. Server returns empty body (0 bytes) when `x-tokenV1` is missing, malformed, or rejected.
* `x-error-code: 8`: User not found.
* Any other value (successful logins and downloads both return `1`): JSON endpoints wrap results in `{"Code": <int>, "Data": <string>}`, and a non-zero `Code` is the failure signal. Binary endpoints have no envelope.
* HTTP/2 requires lowercase header names, so send `x-tokenv1`.

### 5.3 Authentication Options

#### Method 1: In-Tunnel Account Login (`POST /apn/login/v3`)
Client can authenticate directly through the encrypted HTTP/2 tunnel without touching a web browser:
* **Request:** `POST /apn/login/v3`
* **Content-Type:** `multipart/form-data; boundary=<boundary>`
* **Fields:**
  * `email`: User email address
  * `password`: User password
  * `uuid`: Client UUID (e.g. `12345678-1234-1234-1234-123456789abc`)
  * `platform`: `"android"`
  * `needcaptcha`: `"0"`
  * `captcha`: `"captchaInput"`
* **Response:**
  * If successful: JSON `{"Code": 0, "Data": "<serialized_In_Session_JSON>"}`
  * The nested session JSON (**verified live**) contains `UserId`, **`TokenId`** (pass this as `x-tokenv1`; 88 characters), `UserName` and `ImageId`.
  * The obfuscated names `f21470a` / `f21471b` / `f21472c` / `f21473d` come from the decompiled class. They are unverified for the `potato_logic` payload, and the deep-link flow is documented here but **not implemented** in ficfetch (the decryptor was removed as unused).

#### Method 2: Web OAuth Deep-Link Decryption (`potato_logic`)
When a user logs in via Google/Apple or mobile web (`m.fanfiction.net`), the site redirects to intent:
`fanfiction://www.fanfiction.net/potato_logic?b=<BASE64_PAYLOAD>`

Extracted from `com/fictionpress/fanfiction/_exposed_/AP.java` (lines 135-168):
* **Cipher:** `AES/CBC/NoPadding`
* **Key (16 bytes):** `"TurtleMonkey3647"` (`[84, 117, 114, 116, 108, 101, 77, 111, 110, 107, 101, 121, 51, 54, 52, 55]`)
* **IV (16 bytes):** `"MonkeyTurtle*8^%"` (`[77, 111, 110, 107, 101, 121, 84, 117, 114, 116, 108, 101, 42, 56, 94, 37]`)
* **Decryption Procedure:**
  1. Base64-decode parameter `b`.
  2. Decrypt with AES-128-CBC using static Key and IV.
  3. Strip null bytes (`\x00`).
  4. Parse resulting UTF-8 string as `In_Session` JSON to extract `f21471b` (`tokenId`).

#### Method 3: Direct Session Token Reuse
Users who already run the FanFiction.Net Android app can extract `SESSION_TOKENID_V1` from app shared preferences / DataStore and pass it directly to `FicfetchClient`.

---

## 6. Story Download Wire Format (`POST /api/story/download/v2`)

Story download delivers all metadata and all chapters in a single optimized binary stream.

### 6.1 Request
* **Headers:**
  ```http
  :method: POST
  :scheme: https
  :path: /api/story/download/v2
  :authority:
  content-type: multipart/form-data; boundary=----FicfetchBoundary123
  x-tokenV1: <SESSION_TOKENID_V1>
  ```
* **Multipart Payload (`x_json`):**
  ```json
  {
    "StoryId": 5782108,
    "ContentHash": []
  }
  ```
  *(Note: If updating an existing download, `ContentHash` can contain prior 64-bit chapter hashes; passing empty `[]` requests full download of all chapters).*

### 6.2 Binary Response Structure (`C2664q.g`)

The response body is binary (NOT JSON and NOT ZIP). **Verified live** against a 122-chapter story (3,889,618 bytes, consumed exactly):

```
+-------------------------------------------------------------------------------+
| PART 1: METADATA HEADER                                                       |
|   [4 Bytes uint32_le: Length L] + [L Bytes: UTF-8 JSON {Story, Title[]}]      |
+-------------------------------------------------------------------------------+
| PART 2: CHAPTERS                                                              |
|   [4 Bytes uint32_le: chapter count N]                                        |
|   N times:                                                                    |
|     [8 Bytes uint64_le: contentHash]                                          |
|     [4 Bytes uint32_le: chapterLen C]                                         |
|     [C Bytes: UTF-8 HTML Chapter Content]                                     |
+-------------------------------------------------------------------------------+
```

The reference parser is `FfnDownload.parse` in [`ffn_models.dart`](../../lib/src/ffn/ffn_models.dart).

#### JSON Header Structure (verified live):
`{"Story": {...}, "UpdateTime": 0, "Title": ["<chapter 1 title>", ...]}`. `Title` holds one chapter title per chapter. `Story` contains:
* `_id`: Story ID; `UserId` / `UserName`: author
* `Title`, `Summary`
* `Chapters`, `Words`
* `Category1` / `Category2`: fandom names (`Category2` is `""` unless a crossover), mapped to `FicMetadata.fandoms`
* `CharacterNames`: list of character names (e.g. `["Harry P.", "Hermione G."]`), mapped to `FicMetadata.characters`
* `DateSubmit` / `DateUpdate`: Unix timestamps (seconds)
* `StatusId`: `2` = Complete (observed on a completed story; in-progress is assumed to be `1`)
* `Pairs`: JSON string of character-id groups, e.g. `"[[1,3],[8,7]]"`; `""` when the story has none. The ids are the non-zero `CharacterId1-4`, and `CharacterNames` lists their names in the same order, so `[8,7]` with ids `[1,3,7,8]` is the 4th name / the 3rd name. Verified live on two stories (`[[1,3],[8,7]]` and `[[3,6]]`). `CharacterInfo` was empty on every story sampled.
* `GenreId1/2`: genre ids, mapped to their names as `FicMetadata.tags`, in the order the site displays them. Verified live against 82 stories whose genres were known from the story page: 2 Romance, 3 Humor, 4 Drama, 6 Adventure, 7 Mystery, 8 Horror, 10 Angst, 11 Supernatural, 12 Suspense, 13 Sci-Fi, 14 Fantasy, 16 Tragedy, 18 Crime, 19 Family, 20 Hurt/Comfort, 21 Friendship. 5 Poetry, 9 Parody, 15 Spiritual and 17 Western follow the site's search-filter numbering, which every verified id matches. `0` is none; `1` (General) is never displayed beside another genre, so it yields none.
* Numeric ids that are not decoded: `CategoryId1/2`, `CensorId` (rating), `CharacterId1-4`, `LanguageId`, `VerseId1/2`
* Counters: `Reviews`, `Likes`, `Favs`, `Follows`

---

## 7. Discovered API Endpoint Catalog

All routes discovered across `classes.dex` of the Android application:

| Endpoint | Method | Auth Required | Description |
|---|---|---|---|
| `/apn/login/v3` | POST | No | Authenticate user credentials, returns `In_Session` token |
| `/apn/register/v2` | POST | No | Register new account (`username`, `email`, `password`) |
| `/apn/captcha?uuid=...` | GET | No | Download WebP captcha image |
| `/apn/reset/password/v2` | POST | No | Initiate password reset |
| `/apn/verify/penname/v2` | GET | No | Check if username is available |
| `/api/story/download/v2` | POST | **Yes** | Bulk binary download of metadata and all chapters |
| `/api/story/info?id=` | GET | **Yes** | Story metadata lookup |
| `/api/story/basic` | POST | **Yes** | Batch metadata lookup for story IDs |
| `/api/story/chapter?storyid=` | GET | **Yes** | Story chapter index list |
| `/api/story/chapter/text/v3` | GET | **Yes** | Individual chapter text by `storyid`, `chapterid`, `languageid` |
| `/api/story/chapter/text/nocache` | GET | **Yes** | Direct uncached chapter text |
| `/api/story/update/check/v2` | POST | **Yes** | Check updates for cached story list |
| `/api/search/story/v5` | GET | **Yes** | Search stories with query & filters |
| `/api/search/story/facet/v5` | GET | **Yes** | Search faceted story filters |
| `/api/user?id=` | GET | **Yes** | User profile lookup |
| `/api/user/profile/android` | GET | **Yes** | Current authenticated user profile |
| `/api/user/fav/story/delete` | POST | **Yes** | Remove story from favorites |

---

## 8. FicFetch & FicShelf Integration Plan

```
                    FicfetchClient
                          |
             +------------+------------+
             |                         |
     (Direct App API)           (Web / FicHub Fallback)
             |                         |
       FfnApiClient                fetchFfn() / FicHub
             |                         |
       FfnTransport                    |
 (RSA Handshake + AES-GCM + H2)        |
             |                         |
     v3.geolb.com:443           www.fanfiction.net (Cloudflare)
```

1. **`packages/ficfetch/lib/src/ffn/ffn_crypto.dart`**:
   * RSA-4096 OAEP encryption using `rsaN` and `rsaE`.
   * AES-256-GCM cipher framing (`encryptAesGcm`, `decryptAesGcm`, `framePacket`).
2. **`packages/ficfetch/lib/src/ffn/ffn_transport.dart`**:
   * Socket manager connecting to `v3.geolb.com:443`.
   * Sends 516-byte handshake.
   * Wraps socket into bidirectional Streams for `ClientTransportConnection.viaStreams`.
3. **`packages/ficfetch/lib/src/ffn/ffn_api_client.dart`**:
   * `login(email, password)` -> returns the session token string.
   * `downloadStory(storyId, {sessionToken})` -> streams chapters and parses `NeedDownloadStory`.
   * Maps output onto standard `FicMetadata` and `FicContent`.
4. **`FicShelf UI & Settings`**:
   * Add FanFiction.Net credentials / session token entry in `SettingsStore`.
   * Store `x-tokenV1` securely in `FlutterSecureStorage`.
