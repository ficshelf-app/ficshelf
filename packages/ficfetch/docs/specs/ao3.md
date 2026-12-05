# AO3 scraping spec

## Supported URLs

- `https://archiveofourown.org/works/<id>`
- `https://archiveofourown.org/works/<id>/chapters/<chapterid>`
- Mirror domains that must be normalized to `archiveofourown.org`:
  - `archiveofourown.com`, `archiveofourown.net`, `archiveofourown.gay`
  - `ao3.org`, `www.ao3.org`
  - `download.archiveofourown.*` (for download links, not primary fetch)

Normalized canonical URL: `https://archiveofourown.org/works/<id>`.

## Authentication

Some works are marked **Restricted** / only available to logged-in users.
The API accepts a session cookie value per request and sends it as
`_otwarchive_session=<value>`.

When the cookie is missing or invalid, AO3 returns HTML containing:

```text
This work is only available to registered users of the Archive.
```

The API must return an `AuthRequiredException` in that case.

### Programmatic Authentication (`loginAo3`)

To avoid requiring users to manually copy session cookies via DevTools,
`ficfetch` provides `loginAo3`:

1. Sends a `GET` request to `https://archiveofourown.org/users/login` with `Cookie: accepted_tos=20241119`.
2. Extracts the Rails CSRF token from `input[name="authenticity_token"]` or `meta[name="csrf-token"]`, and preserves the initial `_otwarchive_session` cookie if issued.
3. Submits a `POST` request to `https://archiveofourown.org/users/login` (without following redirects) with:
   - `authenticity_token`: extracted CSRF token
   - `user[login]`: username or email
   - `user[password]`: password
   - `user[remember_me]`: `1` (ensuring 14-day persistent cookie)
   - `commit`: `Log In`
4. On HTTP 302 redirect, captures `_otwarchive_session` from the `Set-Cookie` header and resolves the user's canonical username from the redirect `Location` header.
5. On HTTP 200 or invalid credentials, inspects flash messages for error text and throws `AuthFailedException`.

For web clients subject to CORS, `FicfetchProxyClient` routes login through the proxy's `POST /ao3/login` endpoint.


## Example page

Fetched live on 2026-06-25:

- URL: `https://archiveofourown.org/works/16957743`
- Saved snapshot: `test/fixtures/ao3_16957743.html`

### Title

Selector: `h2.title.heading`

```html
<h2 class="title heading">
  for as long as you need us
</h2>
```

### Author

Selector: `a[rel="author"]`

```html
<a href="/users/ballerinaroy/pseuds/ballerinaroy" rel="author">
  ballerinaroy
</a>
```

Author URL: `https://archiveofourown.org/users/ballerinaroy/pseuds/ballerinaroy`.

### Stats block

Selector: `dl.stats`

```html
<dl class="stats">
  <dt class="published">Published:</dt><dd class="published">2018-12-12</dd>
  <dt class="words">Words:</dt><dd class="words">5,873</dd>
  <dt class="chapters">Chapters:</dt><dd class="chapters">1/1</dd>
  ...
</dl>
```

Mapping:

- `Published:` → `created_date` (ISO `YYYY-MM-DD`)
- `Updated:` → `updated_date` (if present; otherwise same as `created_date`)
- `Completed:` → `updated_date` (overrides Updated if present)
- `Words:` → `word_count` (strip commas)
- `Chapters:` → `chapter_count` (integer before the `/`)

### Tags

Collect the `a.tag` links of each kind into its own list. A work page holds
them in `dd` blocks; the blurb on the adult-content warning page uses other
elements:

| Field | Work page | Blurb |
|---|---|---|
| `fandoms` | `dd.fandom` | `h5.fandoms` |
| `pairings` | `dd.relationship` | `li.relationships` |
| `characters` | `dd.character` | `li.characters` |
| `tags` | `dd.freeform` | `li.freeforms` |

Rating, archive warnings and category (`dd.rating`, `dd.warning`,
`dd.category`, and the blurb's `li.warnings`) are dropped.

Relationships are already in `Person/Other Person` form (e.g.
`Harry Potter/Ginny Weasley`). The AO3 relationship separator `*` is only
in the URL; the visible text uses `/`, so no extra normalization is needed.

### Summary

Selector: `div.summary blockquote.userstuff` on a work page, or
`li.work.blurb blockquote.userstuff.summary` on a blurb.

```html
<blockquote class="userstuff">
  <p>First paragraph.</p><p>Second paragraph.<br />Next line.</p>
</blockquote>
```

Converted with the shared summary text rules (see the
[README](../../README.md#summary-text)): paragraphs are separated by a blank
line and `<br>` becomes a newline. Taking the element's plain `.text` instead
runs paragraphs together ("shoulder.“We’ve dealt").

## Error cases

- AO3 down or blocking: a non-200 page response is a `FetchException` carrying
  `statusCode` and `site: 'AO3'`. During its outage from 2026-10-29 (over by
  2026-11-15) AO3 answered **418**, which also appears under maintenance or
  bot-block mode. Since the breach AO3 is less tolerant of bots than before.
  Treat 403, 418, 429, 503 and 52x as "blocked or down", not as a bad link, and
  do not retry harder.
- Work not found: HTML contains `Sorry, we couldn't find the work you were looking for.` → 404.
- Restricted / login required: see Authentication above → 403.
- Adult-content gate: `This work could have adult content...` with a **Proceed** link.
  For metadata-only access we can follow the proceed link when it appears.

## Fetch strategy

AO3 is generally fetchable with a normal HTTP client using a browser-like TLS
fingerprint (e.g. `curl_cffi`). The initial research showed no Cloudflare
challenge when using `impersonate="chrome120"`. Because the user has chosen
CloakBrowser for anti-bot hardening, we will still route AO3 through the same
fetcher abstraction, but it is expected to work with lightweight HTTP as well.

## Full-work fetch (chapter text)

`GET <canonical>?view_adult=true&view_full_work=true` returns every chapter in
one response, so EPUB generation needs a single request.

- Multi-chapter works: one `#chapters div.chapter[id^="chapter-"]` per chapter.
  The title is its `h3.title` text; the body is its `div.userstuff`, minus the
  `h3.landmark` ("Chapter Text") heading. Chapter summaries and notes are not
  included.
- Single-chapter works: the body is `#chapters > div.userstuff`, and the
  chapter is titled with the work title.
- Full-work pages for long fics are large, so this request uses a 60s timeout
  instead of the default 20s.

Fixture: `test/fixtures/ao3_multichapter_90934086.html`.
