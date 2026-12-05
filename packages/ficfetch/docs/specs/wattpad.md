# Wattpad API spec

Wattpad has no usable public API. Its developer API was retired and
`/api_doc` now redirects to a profile path. ficfetch uses the private JSON
endpoints that wattpad.com and the apps call, the same ones FanFicFare,
WattpadDownloader and `wp-mini` use. Everything below was measured logged out
on 2026-12-05.

## Supported URLs

| Input | Normalized |
|---|---|
| `wattpad.com/story/<id>`, `/story/<id>-<slug>`, `/story/<id>-<slug>/parts` | `https://www.wattpad.com/story/<id>` |
| `wattpad.com/<partId>`, `/<partId>-<slug>`, `/<partId>-<slug>/page/<n>`, `/amp/<partId>` | `https://www.wattpad.com/<partId>` |

Hosts: `wattpad.com`, `www.wattpad.com`, `m.wattpad.com`. Language subdomains
(`fr.wattpad.com`) only redirect, so they are not accepted. `/user/<name>` is
rejected. `my.w.tt` (Branch.io) and `w.tt` (Bitly) short links are not
supported: the only ones found did not resolve to stories, and resolving one
takes a request that `normalizeUrl` cannot make.

A chapter URL has no story id, so the canonical form keeps the part id and the
scraper resolves the story. `FicMetadata.source` is always the story URL.

## Requests

A full download is two requests, however long the story.

### 1. Metadata

```
GET https://www.wattpad.com/api/v3/stories/<id>?fields=<fields>
GET https://www.wattpad.com/api/v3/story_parts/<partId>?fields=group(<fields>)
```

The second form returns the story under `group`, so a chapter link costs no
extra request. `fields` used by ficfetch:

```
id,title,user(name),description,completed,mature,tags,categories,
createDate,lastPublishedPart(createDate),numParts,parts(id,title,wordCount)
```

Unknown fields are dropped silently, not rejected.

| `FicMetadata` | Source |
|---|---|
| `title` | `title` |
| `author` | `user.name` (the username; `user.fullname` is a free-form display name) |
| `wordCount` | Sum of `parts[].wordCount` |
| `chapterCount` | `numParts` |
| `tags` | Category names (`categories`, mapped by a constant copy of `/api/v3/categories`; id 0 means none), then `tags`, then `Mature` when `mature` |
| `pairings` | Always empty; Wattpad has no such field |
| `createdDate` | `createDate`, first 10 characters |
| `updatedDate` | `lastPublishedPart.createDate`. `modifyDate` moves on unrelated edits such as a new cover |
| `status` | `completed` → `Completed`, else `Ongoing` |
| `description` | `description`, which is plain text with `\n` line breaks |

`parts[].wordCount` is `ceil(length / 5)`, an estimate from the character
count. It overstated real word counts by 0.8% and 13% on the two stories
checked.

### 2. Chapter text

```
GET https://www.wattpad.com/apiv2/?m=storytext&group_id=<id>&output=zip
```

Returns `application/zip` with one entry per part, named by part id. Each
entry is the part's HTML with no wrapper and no title. ficfetch pairs entries
with `parts` by id and orders chapters by `parts`; the zip's own order is not
relied on. A part listed in `parts` but missing from the zip is a
`ParseException`, and entries not in `parts` are ignored.

Measured: 17 parts in 90 KB, 200 parts in 4.6 MB (2.2 s). `output=json` with
`group_id` answers 400 `"Too many parts; please request zip"`.

The per-part fallback, unused today, is
`/apiv2/?m=storytext&id=<partId>` with no `page` parameter, which returns the
whole part.

## Chapter HTML

Paragraphs are `<p data-p-id="…">`, with `<em>`/`<i>`, `<strong>`/`<b>`,
`<br>` and `<a>` inside. Media come as their own paragraphs:

```html
<p data-media-type="image" data-image-layout="one-horizontal">
  <img data-original-width="…" data-original-height="…" src="https://img.wattpad.com/…">
</p>
<p data-media-type="video" data-video-source="youtube" data-video-id="…"></p>
```

The EPUB builder drops `<img>`, so inline images are not included.

## Paid Stories

Locked chapters of a Paid Story come back as HTTP 200 with a fixed 839-byte
placeholder ("This story is part of the Paid Stories program…") containing an
image from `s3.amazonaws.com/in-app-purchase-content-public/`. ficfetch
detects that host and replaces the chapter with a short notice, so chapter
numbering still matches `numParts`. Free chapters of a paid story download
normally. Fixture: `test/fixtures/wattpad_paid_placeholder.html`.

A login only unlocks chapters the account bought, so ficfetch does not log in.
Mature stories need no login.

## Errors

Not-found is HTTP 400 with a JSON body, never 404:

| Body | Meaning | ficfetch |
|---|---|---|
| `{"error_code":1017,…,"message":"Story not found"}` | Unknown story | `StoryNotFoundException` |
| `{"error_code":1020,…,"message":"Story part not found"}` | Unknown part | `StoryNotFoundException` |
| `{"result":"ERROR","code":463,…}` | No parts for that story (zip) | `StoryNotFoundException` |
| Any other 400, or any other status | | `FetchException` with `site: Site.wattpad` |

The shared `getOrThrow` drops the body, so `wattpad.dart` has its own `_get`
on `retryWithBackoff`.

## Transport

Wattpad sits behind CloudFront, not Cloudflare. Stock curl and `dart:io` are
both served; only an empty `User-Agent` gets a 403. 60 requests, 6 at a time,
were not rate limited. There are no CORS headers, so web goes through the
proxy (`www.wattpad.com` is in `allowedProxyHosts`).

FicHub answers `unknown source` for Wattpad URLs, so `fichubServes` keeps them
out of FicHub entirely.

## Unverified

- Deleted, draft and unpublished parts.
- Rate limits under sustained load.
- Zip limits beyond 200 parts.
