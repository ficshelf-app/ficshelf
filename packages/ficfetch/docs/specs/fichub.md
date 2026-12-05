# FicHub spec

FicHub (<https://fichub.net>) is a third-party archive that serves fanfiction
metadata and finished EPUBs. ficfetch treats it as one **source** next to the
site's own pages and the FFN app API (see [ffn_app_api.md](ffn_app_api.md)).
Implementation: [`lib/src/scrapers/fichub.dart`](../../lib/src/scrapers/fichub.dart).

FicHub's API is documented as unstable (`v0`, "no stability guarantee"). Treat
every field below as observed, not promised. Fixtures in `test/fixtures/fichub_*.json`
are verbatim live responses.

## Role in `FicfetchClient`

| Call | FicHub's part |
| --- | --- |
| `fetchMetadata` | `fetchFichub` (`/api/v0/meta`) is one source. |
| `downloadEpub` | `fetchFichubEpub` (`/api/v0/epub`, then the file) is the "FicHub EPUB" source. |
| `fetchContent` | Not used. FicHub returns finished EPUBs, never chapter text. |

- On by default. `useFichub: false` removes it entirely, so the URL is never
  sent to FicHub. The app exposes this as Settings → FicHub.
- With `raceSources: true` (default) it starts alongside the other sources and
  the first success wins. With `raceSources: false` it is tried **last**, only
  after the FFN app and the site have failed.
- A win is reported as `FicSource.fichub` through `onSource`.
- It is not gated by site. Whatever `normalizeUrl` accepts is offered to
  FicHub.
- **Privacy:** every URL asked about is disclosed to FicHub, a third party.
- On web, `fichub.net` serves no CORS headers, so requests ride the proxy
  client (`fichub.net` is in `allowedProxyHosts`).

## Endpoints

Both are `GET` with the fic's canonical URL in the `q` query parameter.

| Endpoint | Returns |
| --- | --- |
| `https://fichub.net/api/v0/meta?q=<url>` | The `meta` object only. |
| `https://fichub.net/api/v0/epub?q=<url>` | `epub_url` (relative), `slug`, `urls`, `hashes`, and a nested `meta`. |

Headers: `Accept: application/json` and a `User-Agent`. FicHub's docs ask
callers to identify themselves with a project name and contact info
(`name/version +contact`). ficfetch defaults to `defaultFichubUserAgent`;
applications should pass their own as `fichubUserAgent`.

`/meta` runs the same lookup and export path as `/epub` on FicHub's side, so
it is not a cheaper probe. Unauthenticated requests are also deliberately slowed
by about a second.

### EPUB download

1. Call `/api/v0/epub`. Read `epub_url` (falling back to `urls.epub`). It is
   relative to `https://fichub.net`.
2. `GET` that URL. It is content-addressed (`?h=<md5>`, equal to `hashes.epub`),
   so the file for a given hash never changes.
3. The bytes are returned as-is. A caller-supplied cover is added with
   `addEpubCover`, and only when one is provided (an EPUB that already has a
   cover keeps its own otherwise).

File name: `<title> - <author>.epub` from the nested `meta`; else `<slug>.epub`;
else the last path segment of `epub_url`; else `fic.epub`. Names are passed
through `sanitizeFilename`.

## Errors

FicHub reports **every** failure as HTTP 200 with an `err` field, so the status
code proves nothing on its own.

| Condition | Result |
| --- | --- |
| HTTP 429 | `FetchException`. Retried up to 3 times with backoff, honouring `Retry-After`. |
| Any other non-200, including the EPUB file download | `FetchException('FicHub returned status N')`, with `statusCode` and `fichub: true`. |
| Body is not JSON, or not a JSON object | `FetchException`. An upstream fault, not a statement about the story. |
| `err` present and not `0` | `FetchException('FicHub could not produce this fic …')`, with `fichub: true`. |
| `err: -7` | The same `FetchException`, also flagged `declined: true`. |
| No `title` in meta | `FetchException`. |
| No `epub_url` | `FetchException`. |

**FicHub never produces `StoryNotFoundException`.** This is deliberate.

- `err: -1, ret: 1` is "unknown source or ident format".
- `err: -1, ret: 2` is "understood the source, could not produce the fic".
- Neither is a statement that the fic does not exist. On 2026-10-03 a live SIYE
  story (HTTP 200 on the site) came back as `err: -1, ret: 2, msg: "unable to
  find fic"`, because FicHub does not fetch SIYE on demand the way it does AO3
  and FFN.
- Reporting that as not-found would make a caller discard a story that is still
  up. A `FetchException` also ranks below a definitive error in the failure
  selection, so a real `StoryNotFoundException` from a first-party parser wins.

`err: -7` means exports are disabled for the fic ("possibly due to author
request"). It is a `FetchException` with `declined: true`: the source answered and
will not serve this fic, so retrying cannot help. In the failure selection a
declined answer ranks **below** every other `FetchException`, so a real refusal
from the story's own site (AO3's 418 during an outage, say) is what the caller
sees, not FicHub's faster and less relevant "no".

Other documented failures, handled as the generic `err` case: `err: -429`
(rate limit, with `retry_after`) and `err: -403` (bad token). Datacenter IPs
are blocked unless the caller holds an API token, which ficfetch does not
support.

## Metadata mapping (`parseFichub`)

| `FicMetadata` | FicHub field | Notes |
| --- | --- | --- |
| `title` | `title` | Required. |
| `author` | `author` | |
| `source` | _(caller)_ | The canonical URL ficfetch normalised. FicHub's own `source` echo is **not** used: it comes back decorated (`?view_adult=true` on AO3, a slug on FFN). |
| `site` | _(caller)_ | Taken from the caller's normalised URL, never from FicHub. |
| `wordCount` | `words` | Number or numeric string. |
| `chapterCount` | `chapters` | Number or numeric string. |
| `createdDate` / `updatedDate` | `created` / `updated` | `2022-03-05T19:43:19` narrowed to `yyyy-MM-dd`. |
| `status` | `status` | `complete` becomes `Completed`; anything else is `Ongoing`. |
| `description` | `description` | HTML blurb converted to plain text, keeping line breaks (see [Summary text](../../README.md#summary-text)). |
| `tags`, `pairings`, `fandoms`, `characters` | `rawExtendedMeta` | Per site, below. |

Tags, matching the first-party parser for each site:

- **AO3**: `freeform` → `tags`, `relationship` → `pairings`, `fandom` →
  `fandoms`, `character` → `characters`, each a list of strings. `category`
  and `rating` are dropped, as in `parseAo3`.
- **FFN** (and anything else): `genres` split on `/` (`Hurt/Comfort` kept
  whole) → `tags`; `raw_fandom` → `fandoms`, except on a crossover
  (`crossover: true`); `characters` split on `,` → `characters`.

## Known limits

- **Staleness.** FicHub serves its own cache and refreshes on its own schedule,
  so its metadata can lag a fresh scrape. A race can therefore return an older
  answer than the site would have.
- **AO3.** FicHub reportedly stopped serving AO3 around 2026-11-02, when AO3
  itself was offline. What `/api/v0/epub` now returns for an AO3 URL
  (`err -7`, another error, or a timeout) has not been confirmed. Any such
  response becomes a `FetchException`, so the other sources still apply, and
  `err -7` is additionally flagged `declined`.
- **Concurrency.** FicHub asks callers not to make concurrent requests. A
  racing client does run FicHub alongside other sources, but never issues two
  FicHub requests for one call.
- **Unstable API.** A shape change shows up as a `FetchException` or a missing
  field, not a crash.
