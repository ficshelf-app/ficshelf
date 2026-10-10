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

The API must return a 403/401-style error in that case.

## Example page

Fetched live on 2026-06-25:

- URL: `https://archiveofourown.org/works/16957743`
- Saved snapshot: `research/ao3_16957743.html`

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

### Tags (flat normalized list)

Collect every `a.tag` from the following `dd` blocks:

- `dd.rating.tags`
- `dd.warning.tags`
- `dd.category.tags`
- `dd.fandom.tags`
- `dd.relationship.tags`
- `dd.character.tags`
- `dd.freeform.tags`

Example relationships are already in `Person/Other Person` form (e.g.
`Harry Potter/Ginny Weasley`). The AO3 relationship separator `*` is only
in the URL; the visible text uses `/`, so no extra normalization is needed.

Return the tags as a single flat list.

## Error cases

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
