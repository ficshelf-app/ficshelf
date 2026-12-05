# FicFetch

A Dart library, CLI, and proxy server for scraping fanfiction metadata, downloading chapter text, and building EPUBs from AO3 (Archive of Our Own), FanFiction.net, SIYE (Sink Into Your Eyes), and Wattpad.

Part of the [FicShelf](https://github.com/ficshelf-app/ficshelf) monorepo under `packages/ficfetch`.

It is designed for Flutter. Native clients use `IOClient` (and direct TCP for FanFiction.net's app API), while web clients use `FicfetchProxyClient` and `FfnApiClient.viaProxy` to route around CORS and browser socket limitations.

## Supported sites

| Site | URL pattern | Canonical form |
|------|-------------|----------------|
| AO3 | `archiveofourown.org/works/<id>` (also `.com`, `.net`, `.gay`, `archive.transformativeworks.org`, `ao3.org`) | `https://archiveofourown.org/works/<id>` |
| FanFiction.net | `fanfiction.net/s/<id>/…` (also `m.` and `www.`) | `https://www.fanfiction.net/s/<id>/1/<slug>` |
| SIYE | `siye.co.uk/viewstory.php?sid=<id>` (also `www.`) | `https://siye.co.uk/viewstory.php?sid=<id>` |
| Wattpad | `wattpad.com/story/<id>…` or a chapter link `wattpad.com/<partId>…` (also `www.`, `m.`, `/amp/<partId>`) | `https://www.wattpad.com/story/<id>`, or `https://www.wattpad.com/<partId>` for a chapter. `FicMetadata.source` is always the story URL |

## Installation

Within the FicShelf monorepo, `ficfetch` resolves through the Dart pub workspace:

```yaml
# pubspec.yaml
dependencies:
  ficfetch:
```

For external projects or standalone use:

```yaml
dependencies:
  ficfetch:
    path: /path/to/ficshelf/packages/ficfetch
```

## Library

```dart
import 'package:http/http.dart' show IOClient;
import 'package:ficfetch/ficfetch.dart';

void main() async {
  final client = FicfetchClient(
    IOClient(),
    ffnScrapeLimit: ffnScrapeChapterLimit, // optional cap (15 chapters)
  );

  final meta = await client.fetchMetadata(
    'https://archiveofourown.org/works/16957743',
  );
  print(meta.title);  // "for as long as you need us"
  print(meta.author); // "ballerinaroy"

  // For restricted AO3 works, pass a session token (or use client.loginAo3).
  // See docs/specs/ao3.md and docs/integrations/ao3.md in the repo root.
  final restricted = await client.fetchMetadata(
    'https://archiveofourown.org/works/12345',
    ao3SessionToken: 'your_otwarchive_session_value',
  );

  // Download EPUB bytes (with an optional PNG cover image):
  final epub = await client.downloadEpub(
    'https://archiveofourown.org/works/16957743',
  );
  print(epub.fileName); // "for as long as you need us - ballerinaroy.epub"
  print(epub.bytes.length);

  client.close();
}
```

Key options on `FicfetchClient` and its fetch methods:

- `proxyClient`: optional secondary `http.Client` raced against the primary client.
- `ffnApi`: `FfnApiClient` instance used when `ffnSessionToken` is supplied (defaults to direct TCP via `FfnApiClient()`; pass `FfnApiClient.viaProxy(...)` on web).
- `ffnScrapeLimit`: optional max chapter count for unauthenticated FFN web scraping (e.g. `ffnScrapeChapterLimit = 15`); longer stories throw `ChapterLimitException`.
- `useFichub`: set `false` per call on `fetchMetadata` or `downloadEpub` to keep the URL off FicHub entirely (defaults to `true`).
- `raceSources`: set `false` to try sources one at a time in priority order instead of racing them concurrently (defaults to `true`).
- `source` (`fetchMetadata` only): restrict the request to a single `FicSource` (`ffnApp`, `direct`, `proxy`, or `fichub`).
- `onSource`: callback receiving the `FicSource` that answered the request.

## Command line

```console
$ dart run ficfetch <url>              # or: dart run bin/ficfetch.dart <url>
```

```json
{
  "title": "for as long as you need us",
  "author": "ballerinaroy",
  "source": "https://archiveofourown.org/works/16957743",
  "wordCount": 5873,
  "chapterCount": 1,
  "tags": ["The Deathly Hallows", "Angst", "..."],
  "pairings": ["Harry Potter/Ginny Weasley", "..."],
  "fandoms": ["Harry Potter - J. K. Rowling"],
  "characters": ["Harry Potter", "Ron Weasley", "..."],
  "createdDate": "2018-12-12",
  "updatedDate": "2018-12-12",
  "site": "ao3",
  "status": "Completed",
  "description": "..."
}
```

| Flag | Description |
|------|-------------|
| `-e, --epub` | Download EPUB rather than metadata JSON |
| `-o, --output <path>` | Write EPUB output to specified path |
| `-t, --token <t>` | AO3 session token, for restricted works |
| `--compact` | Print the JSON on a single line |
| `-p, --pretty` | Print indented JSON (default) |
| `-h, --help` | Show help |

Errors go to stderr as JSON (`{"error": "...", "message": "..."}`), so `stdout` stays pipeable into `jq` on success:

```console
$ dart run ficfetch "$url" --compact | jq -r .title
```

Exit codes let scripts branch on the failure kind:

| Code | Meaning |
|------|---------|
| 0 | Success |
| 1 | Fetch failed (network, timeout, upstream error) |
| 2 | Bad usage or unsupported URL |
| 3 | Story not found |
| 4 | Authentication required |
| 5 | Response could not be parsed |

The CLI and `ficfetch-server` wrap requests in `CurlImpersonateClient` (Chrome Android profile). Real TLS impersonation is active on iOS and Android. On desktop platforms where native `libcurl-impersonate` is unavailable, both binaries fall back to plain `dart:io` and print a warning to `stderr`.

## Authentication and the FanFiction.net app API

`FicfetchClient` exposes login helpers for both AO3 and FanFiction.net:

- `loginAo3({required String username, required String password, bool rememberMe = true})`
  returns an `Ao3AuthSession` (`sessionToken` + `username`). It tries the
  direct client first and falls back once to `proxyClient` on `FetchException`
  (never racing credentials or retrying `AuthFailedException`). Standalone
  `loginAo3(client, ...)` is also exported.
- `loginFfn({required String email, required String password})` authenticates
  with FanFiction.net's official Android app API and returns an
  `ffnSessionToken` string.

When `ffnSessionToken` is passed to `fetchMetadata`, `fetchContent`, or `downloadEpub` for an FFN URL, `ficfetch` queries FFN's app servers over an encrypted HTTP/2 tunnel on port 443 (`v3.geolb.com`, `v3d.geolb.com`, `69.67.149.83`), bypassing Cloudflare and fetching all chapters in a single binary payload (see [`docs/specs/ffn_app_api.md`](docs/specs/ffn_app_api.md)).

## Chapter text and EPUB generation

`fetchContent` returns the full text as a `FicContent` (metadata plus a `List<Chapter>` of raw site HTML), and `buildEpub` turns that into an EPUB 3:

```dart
final content = await client.fetchContent('https://siye.co.uk/viewstory.php?sid=130301');
final epub = buildEpub(content); // FicEpub, same type downloadEpub returns
```

| Site | Strategy |
|------|----------|
| AO3 | One request: `?view_adult=true&view_full_work=true` |
| SIYE | Story + author pages for metadata, plus one print-view request: `viewstory.php?action=printable&sid=<id>&textsize=0&chapter=all` |
| Wattpad | Two requests: story metadata from `/api/v3/stories/<id>` (or `/api/v3/story_parts/<partId>`), then every chapter in one zip from `/apiv2/?m=storytext&group_id=<id>&output=zip`. Locked Paid Stories chapters become a short notice |
| FFN | With `ffnSessionToken`: one app API call (`POST /api/story/download/v2`), falling back to scraping on non-auth errors. Without it (or on fallback): one request per chapter, `chapterDelay` (default 1s) apart; chapter 1 races direct vs. proxy and the rest continue on the winner. `isCancelled` stops the crawl between chapters |

`downloadEpub` races this first-party path against FicHub's EPUB endpoint (unless `useFichub: false`) and returns whichever finishes first. When `coverImage` (PNG bytes) is passed, `buildEpub` embeds it in first-party EPUBs and `addEpubCover` adds it to FicHub EPUBs that do not already declare a cover. When FicHub wins, an in-flight FFN crawl is cancelled. FicHub only ever returns finished EPUBs, so `fetchContent` never involves it.

## Web usage (behind CORS)

On web, same-origin policy prevents direct fetches to fanfiction sites, and browsers cannot open raw TCP sockets for FFN's app API. Use the built-in `FicfetchProxyClient` and `FfnApiClient.viaProxy`:

```dart
import 'package:http/browser_client.dart' show BrowserClient;
import 'package:ficfetch/ficfetch.dart';

const proxyBase = 'https://api.ficshelf.app';
final browser = BrowserClient();

final client = FicfetchClient(
  FicfetchProxyClient(inner: browser, proxyBase: proxyBase),
  ffnApi: FfnApiClient.viaProxy(browser, proxyBase: proxyBase),
);

final meta = await client.fetchMetadata(
  'https://archiveofourown.org/works/16957743',
);
```

`FicfetchProxyClient` rewrites requests to `/fetch?url=…`, repackages AO3 session/TOS cookies into `X-AO3-Session` and `X-AO3-Accepted-TOS` headers, and routes `loginAo3` through `POST /ao3/login`. The proxy itself is described under [Proxy server](#proxy-server-ficfetch-server).

## FicHub as a fallback racer

FanFiction.net sits behind Cloudflare, which blocks on TLS fingerprint rather than headers, so direct scraping can start failing intermittently. [FicHub](https://fichub.net/api) is a third-party archive that joins the race by default:

```dart
final client = FicfetchClient(IOClient());

final meta = await client.fetchMetadata('https://www.fanfiction.net/s/5782108/1/');
```

By default, `fetchMetadata` races the FFN app API (when `ffnSessionToken` is set), the direct client, the optional proxy, and FicHub, returning the first success. FicHub's payload is mapped onto the same `FicMetadata` shape, so it is indistinguishable from a first-party scrape (pass `onSource` to inspect which `FicSource` answered).

> [!WARNING]
> When FicHub is enabled (`useFichub: true`, the default), every requested URL is disclosed to FicHub, a third-party operator. Pass `useFichub: false` to keep URLs off FicHub completely, or `raceSources: false` to query FicHub only after earlier sources fail.

Caveats:

- A winner is not a better answer. FicHub's data is their parse of someone else's site and can be staler than a fresh direct scrape. A race returns whichever finished first, not whichever is most accurate.
- FicHub never reports "not found". When it cannot produce a fic it returns `err: -1`, which ficfetch surfaces as a `FetchException`: a transient failure, not a deletion. This is deliberate. A live SIYE story returns exactly that response, because FicHub does not fetch SIYE on demand the way it does for AO3 and FFN, and treating that as "gone" would tell callers to cache away a story that is still up. A real `StoryNotFoundException` from ficfetch's own parser still wins the race.
- A declined answer ranks last. FicHub's `err: -7` ("exports are unavailable for this fic, possibly due to author request") becomes a `FetchException` with `declined: true`. When every contestant fails, a declined answer loses to any other `FetchException`, so a real refusal from the story's own site (such as AO3's 418 while it is down) is the one reported.

ficfetch offers every site it parses to FicHub, SIYE included, except Wattpad. FicHub answers "unknown source" for Wattpad URLs, so `fichubServes(Site.wattpad)` returns false and ficfetch never sends them. Requests to FicHub are serialized per isolate.

On web, FicHub is reached through your proxy client if you have one: `fichub.net` serves no CORS headers, so a browser cannot call it directly.

FicHub asks callers to send a `User-Agent` identifying the application and carrying contact information. Override the default per call:

```dart
final meta = await client.fetchMetadata(
  'https://www.fanfiction.net/s/5782108/1/',
  fichubUserAgent: 'myapp/1.2 (+https://example.com)',
);
```

## Debugging a failed race

When every contestant fails, only one error is rethrown, and it is often the least informative. Pass `debugLog` to see all of them:

```dart
final client = FicfetchClient(
  IOClient(),
  debugLog: (line) => developer.log(line, name: 'ficfetch'),
);
```

```
[ficfetch] direct starting
[ficfetch] FicHub starting
[ficfetch] direct failed after 2103ms: FetchException: FanFiction.net returned
           an anti-bot challenge...
[ficfetch] FicHub failed after 940ms: FetchException: FicHub could not produce
           this fic (err -1, ret 2): unable to find fic
[ficfetch]   direct -> FetchException: ...
      #0      fetchFfn (package:ficfetch/src/scrapers/ffn.dart:247:10)
      #1      ...
[ficfetch]   FicHub -> FetchException: ...
      #0      fetchFichub (package:ficfetch/src/scrapers/fichub.dart:57:26)
      #1      ...
[ficfetch] all 2 contestants failed; rethrowing FetchException from "direct"
```

Contestants are also named when one wins, and when a loser fails *after* the race was decided, which is otherwise silently swallowed. Nothing is logged when `debugLog` is null.

## Proxy server (`ficfetch-server`)

The package includes a Dart HTTP proxy (`bin/server.dart`, exposed as `ficfetch-server`) for web clients that cannot send cross-origin requests or open raw TCP sockets:

```console
$ dart run ficfetch:ficfetch-server [port] [host]   # defaults: 8080, 0.0.0.0
```

| Endpoint | Purpose |
|----------|---------|
| `GET /fetch?url=<encoded>` | Fetches pages from `allowedProxyHosts` (AO3, FFN, SIYE, Wattpad, and `fichub.net`), reconstructing AO3 cookies from `X-AO3-Session` and `X-AO3-Accepted-TOS` |
| `POST /ao3/login` | Authenticates `{username, password, remember_me?}` against AO3 and returns an `Ao3AuthSession` JSON object |
| `POST /ffn/api` | Relays `{path, fields?, token?}` for the app API paths `isAllowedFfnProxyPath` accepts (`/apn/login/v3`, `/api/story/info`, `/api/story/download/v2`) over FFN's encrypted app tunnel |

CORS headers are emitted for `localhost`, `127.0.0.1`, `ficshelf.app`, and `*.ficshelf.app`. A Docker Compose + Caddy setup lives under `deploy/`.

## Response model

```dart
enum Site { ao3, ffn, siye, wattpad }

enum FicSource { ffnApp, direct, proxy, fichub }

class FicMetadata {
  final String title;
  final String author;
  final String source;
  final int? wordCount;
  final int? chapterCount;
  final List<String> tags;     // freeform tags and genres only
  final List<String> pairings;
  final List<String> fandoms;
  final List<String> characters;
  final String? createdDate;   // ISO 8601 "yyyy-MM-dd"
  final String? updatedDate;
  final Site site;             // ao3 | ffn | siye | wattpad
  final String status;         // "Completed" | "Ongoing"
  final String? description;

  Map<String, dynamic> toJson();  // JSON-serializable
}

class Chapter {
  final int index;
  final String title;
  final String html;
}

class FicContent {
  final FicMetadata metadata;
  final List<Chapter> chapters;
}

class FicEpub {
  final Uint8List bytes;
  final String fileName;
  final FicMetadata? metadata;
}

class Ao3AuthSession {
  final String sessionToken;
  final String? username;

  factory Ao3AuthSession.fromJson(Map<String, dynamic> json);
  Map<String, dynamic> toJson();
}
```

## Exceptions

All exceptions extend the sealed `FicfetchException` class:

| Exception | Meaning |
|-----------|---------|
| `UnsupportedUrlException` | URL host not recognized or missing required identifiers |
| `AuthRequiredException` | Story requires authentication (restricted AO3 work, malformed AO3 session token, or rejected FFN session token) |
| `AuthFailedException` | Login failed (e.g. invalid username/email or password) |
| `StoryNotFoundException` | Story not found on the target site |
| `ChapterLimitException` | FFN story exceeds `ffnScrapeLimit` chapters when scraped without a working FFN app login |
| `ParseException` | Page or API payload received but could not be parsed |
| `FetchException` | Upstream fetch failed (timeout, block, transport error, or declined FicHub response) |

A `FetchException` carries optional detail so callers need not parse its message:

| Field | Meaning |
|-------|---------|
| `statusCode` | HTTP status of the refusing response, when there was one |
| `site` | The `Site` that refused, when it was the fic's own site |
| `fichub` | FicHub refused |
| `declined` | The source answered but deliberately won't serve this fic (author opt-out, takedown, delisting). Retrying cannot help |

## Summary text

Every parser turns a site's HTML summary into plain text the same way: markup and styling are dropped, `<br>` becomes a newline, and `<p>` and other block elements become paragraphs separated by a blank line. Source-code whitespace is ignored. The shared helper is `htmlToText` in `lib/src/scrapers/common.dart`; the exported `plainText(String)` applies it to a string, keeping the string's own line breaks.

## Testing

```bash
dart pub get
dart test
```

Parser tests run offline against fixtures in `test/fixtures/`. Live network tests are tagged `live` (see `dart_test.yaml`) and skipped by default. Run them with:

```bash
dart test -t live --run-skipped
```

## Further reading

- [`docs/specs/ao3.md`](docs/specs/ao3.md): AO3 scraping and authentication spec
- [`docs/specs/fanfiction_net.md`](docs/specs/fanfiction_net.md): FFN web scraping spec
- [`docs/specs/ffn_app_api.md`](docs/specs/ffn_app_api.md): FFN Android app encrypted HTTP/2 protocol spec
- [`docs/specs/fichub.md`](docs/specs/fichub.md): FicHub v0 integration spec
- [`docs/specs/siye.md`](docs/specs/siye.md): SIYE scraping spec
- [`docs/specs/wattpad.md`](docs/specs/wattpad.md): Wattpad API spec
- [`docs/research/bot_bypass.md`](docs/research/bot_bypass.md): TLS fingerprint and anti-bot measurements
