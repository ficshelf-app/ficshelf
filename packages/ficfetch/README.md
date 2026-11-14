# FicFetch

A Dart library for scraping fanfiction metadata from **AO3** (Archive of Our Own),
**FanFiction.net**, and **SIYE** (Sink Into Your Eyes).

Part of the [FicShelf](https://github.com/ficshelf-app/ficshelf) monorepo under `packages/ficfetch`.

Designed for use in Flutter — native clients use `IOClient`, web clients inject a
custom proxy-based `http.Client` to overcome CORS limitations.

## Integration

Within the FicShelf monorepo, `ficfetch` is resolved natively via Dart Pub Workspaces:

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

## Usage

### CLI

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
  "tags": ["Teen And Up Audiences", "Major Character Death", "..."],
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
| `--compact` | Print the JSON on a single line (default is indented) |
| `-p, --pretty` | Print indented JSON |
| `-h, --help` | Show help |

Errors go to stderr as JSON (`{"error": "...", "message": "..."}`), so
`stdout` stays pipeable into `jq` on success:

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

The CLI uses `curl-impersonate` (Chrome Android profile) to get past the bot
protection on AO3 and FanFiction.net, the same as `ficfetch-server`.

### Library

```dart
import 'package:http/http.dart' show IOClient;
import 'package:ficfetch/ficfetch.dart';

void main() async {
  final client = FicfetchClient(IOClient());

  final meta = await client.fetchMetadata(
    'https://archiveofourown.org/works/16957743',
  );
  print(meta.title);  // "for as long as you need us"
  print(meta.author); // "ballerinaroy"

  // For restricted AO3 works, pass a session token (or use loginAo3).
  // See packages/ficfetch/docs/specs/ao3.md and docs/integrations/ao3.md
  final restricted = await client.fetchMetadata(
    'https://archiveofourown.org/works/12345',
    ao3SessionToken: 'your_otwarchive_session_value',
  );

  // Download EPUB bytes:
  final epub = await client.downloadEpub(
    'https://archiveofourown.org/works/16957743',
  );
  print(epub.fileName); // "for as long as you need us - ballerinaroy.epub"
  print(epub.bytes.length);
}
```

### Chapter text and EPUB generation

`fetchContent` returns the full text as a `FicContent` (metadata plus a
`List<Chapter>` of raw site HTML), and `buildEpub` turns that into an EPUB 3:

```dart
final content = await client.fetchContent('https://siye.co.uk/viewstory.php?sid=130301');
final epub = buildEpub(content); // FicEpub, same type downloadEpub returns
```

| Site | Strategy |
|------|----------|
| AO3 | One request: `?view_adult=true&view_full_work=true` |
| SIYE | Story + author pages for metadata, plus one print-view request: `viewstory.php?action=printable&sid=<id>&textsize=0&chapter=all` |
| FFN | One request per chapter, `chapterDelay` (default 1s) apart. Chapter 1 races direct vs. proxy; the rest continue on the winner. `isCancelled` stops the crawl between chapters |

`downloadEpub` races this first-party path against FicHub's EPUB endpoint and
returns whichever finishes first. When FicHub wins, an in-flight FFN crawl is
cancelled. FicHub only ever returns finished EPUBs, so `fetchContent` never
involves it.

### Web usage (behind CORS)

On web, same-origin policy prevents direct fetches to fanfiction sites.
Create a proxy-backed client instead:

```dart
import 'package:ficfetch/ficfetch.dart';

// Your custom client that routes through a proxy server
final proxyClient = MyProxyClient('https://my-proxy.example.com');
final client = FicfetchClient(proxyClient);

final meta = await client.fetchMetadata(
  'https://archiveofourown.org/works/16957743',
);
```

Any `http.Client` implementation works — the library only calls `get(Uri)` and
reads the response body.

### FicHub as a fallback racer

FanFiction.net sits behind Cloudflare, which blocks on TLS fingerprint rather
than headers — so it goes stale without warning and starts failing
intermittently. [FicHub](https://fichub.net/api) is a third-party archive that
has already solved that problem, so it always joins the race:

```dart
final client = FicfetchClient(IOClient());

final meta = await client.fetchMetadata('https://www.fanfiction.net/s/5782108/1/');
```

`fetchMetadata` races the direct client, the optional proxy, and FicHub, and
returns the first success. FicHub's payload is mapped
onto the same `FicMetadata` shape, so it is indistinguishable from a
first-party scrape.

Three things worth knowing:

- **Every requested URL is disclosed to FicHub**, a third-party operator. There
  is no way to turn this off.
- **A winner is not a better answer.** FicHub's data is their parse of
  someone else's site and can be staler than a fresh direct scrape. A race
  returns whichever finished first, not whichever is most accurate.
- **FicHub never reports "not found".** When it cannot produce a fic it
  returns `err: -1`, which ficfetch surfaces as a `FetchError` — a transient
  failure, not a deletion. This is deliberate: a *live* SIYE story returns
  exactly that response, because FicHub does not fetch SIYE on demand the way
  it does for AO3 and FFN. Treating that as "gone" would tell callers to cache
  away a story that is still up. A real `StoryNotFoundError` from ficfetch's
  own parser still wins the race.
- **A declined answer ranks last.** FicHub's `err: -7` ("exports are
  unavailable for this fic, possibly due to author request") becomes a
  `FetchError` with `declined: true`. When every contestant fails, a declined
  answer loses to any other `FetchError`, so a real refusal from the story's
  own site (such as AO3's 418 while it is down) is the one reported.

All sites ficfetch parses are offered to FicHub, including SIYE. FicHub
indexes far more sources than ficfetch has adapters for.

On web, FicHub is reached through your proxy client if you have one:
`fichub.net` serves no CORS headers, so a browser cannot call it directly.

FicHub asks callers to send a `User-Agent` identifying the application and
carrying contact information. Override the default per call:

```dart
final meta = await client.fetchMetadata(
  'https://www.fanfiction.net/s/5782108/1/',
  fichubUserAgent: 'myapp/1.2 (+https://example.com)',
);
```

### Debugging a failed race

When every contestant fails you get one error back, but usually it is the
*least* interesting one — the others explain what went wrong. Pass `debugLog`
to see all of it:

```dart
final client = FicfetchClient(
  IOClient(),
  debugLog: (line) => developer.log(line, name: 'ficfetch'),
);
```

```
[ficfetch] direct starting
[ficfetch] FicHub starting
[ficfetch] direct failed after 2103ms: FetchError: FanFiction.net returned
           an anti-bot challenge...
[ficfetch] FicHub failed after 940ms: FetchError: FicHub could not produce
           this fic (err -1, ret 2): unable to find fic
[ficfetch]   direct -> FetchError: ...
      #0      fetchFfn (package:ficfetch/src/scrapers/ffn.dart:247:10)
      #1      ...
[ficfetch]   FicHub -> FetchError: ...
      #0      fetchFichub (package:ficfetch/src/scrapers/fichub.dart:57:26)
      #1      ...
[ficfetch] all 2 contestants failed; rethrowing FetchError from "direct"
```

Contestants are also named when one wins, and when a loser fails *after* the
race was decided — the case that is otherwise silently swallowed. Nothing is
logged when `debugLog` is null.

## Supported sites

| Site | URL pattern | Canonical form |
|------|-------------|----------------|
| AO3 | `archiveofourown.org/works/<id>` (also `.com`, `.net`, `.gay`, `ao3.org`) | `https://archiveofourown.org/works/<id>` |
| FanFiction.net | `fanfiction.net/s/<id>/…` (also `m.` and `www.`) | `https://www.fanfiction.net/s/<id>/1/<slug>` |
| SIYE | `siye.co.uk/viewstory.php?sid=<id>` | `https://siye.co.uk/viewstory.php?sid=<id>` |

## Response model

```dart
class FicMetadata {
  String title;
  String author;
  String url;
  int? wordCount;
  int? chapterCount;
  List<String> tags;
  String? createdDate;   // ISO 8601 "yyyy-MM-dd"
  String? updatedDate;
  Site site;              // ao3 | fanfictionNet | siye
  String status;          // "Completed" | "Ongoing"
  String? description;

  Map<String, dynamic> toJson();  // JSON-serializable
}

class FicEpub {
  Uint8List bytes;
  String fileName;
  FicMetadata? metadata;
}
```

## Exceptions

| Exception | Meaning |
|-----------|---------|
| `UnsupportedUrlError` | URL host not recognized or missing required identifiers |
| `AuthRequiredError` | AO3 work requires authentication (restricted or invalid session) |
| `StoryNotFoundError` | Story not found on the target site |
| `ParseError` | Page fetched but metadata could not be parsed |
| `FetchError` | Upstream fetch failed (timeout, block, transport error) |

A `FetchError` carries optional detail so callers need not parse its message:

| Field | Meaning |
|-------|---------|
| `statusCode` | HTTP status of the refusing response, when there was one |
| `site` | Who refused: `AO3`, `FanFiction.net`, `SIYE` or `FicHub` |
| `declined` | The source answered but deliberately won't serve this fic (author opt-out, takedown, delisting). Retrying cannot help |

### Summary text

Every parser turns a site's HTML summary into plain text the same way: markup
and styling are dropped, `<br>` becomes a newline, and `<p>` and other block
elements become paragraphs separated by a blank line. Source-code whitespace is
ignored. The shared helper is `htmlToText` in `lib/src/scrapers/internal.dart`.

## Testing

```bash
dart pub get
dart test
```

Fixture HTML files in `test/fixtures/` enable parser tests without network access.

