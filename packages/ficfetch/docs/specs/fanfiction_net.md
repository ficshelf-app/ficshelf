# FanFiction.net scraping spec

> [!NOTE]
> For the high-speed official mobile app protocol bypassing Cloudflare completely, see [`ffn_app_api.md`](ffn_app_api.md). The spec below describes the fallback web HTML scraping engine.

## Supported URLs

- `https://www.fanfiction.net/s/<id>/<chapter>/[title-slug]`
- `https://m.fanfiction.net/s/<id>/<chapter>/[title-slug]`

Both `www.` and `m.` must be normalized to `https://www.fanfiction.net/s/<id>/1/<title-slug>`.

## Anti-bot approach

FanFiction.net sits behind Cloudflare and returns a `Just a moment...`
challenge page for naive scrapers. After reviewing recent GitHub projects
(FanFicFare, ffn_scraper, cloudscraper, curl_cffi, undetected-chromedriver),
the chosen countermeasure is **CloakBrowser** with Playwright, as requested.

CloakBrowser supplies a patched Chromium binary that passes Cloudflare
Turnstile and fingerprint checks. The planned implementation uses
`cloakbrowser.launch()` / `launch_async()` to fetch the first chapter page,
then extracts metadata from the rendered HTML.

## Example page

Fetched live on 2026-06-25:

- URL: `https://www.fanfiction.net/s/5782108/1/Harry-Potter-and-the-Methods-of-Rationality`
- Saved snapshot: `test/fixtures/ffn_5782108.html`

### Title and author

Both live inside `#profile_top`:

```html
<div id="profile_top" ...>
  <b class="xcontrast_txt">Harry Potter and the Methods of Rationality</b>
  ...
  <a class="xcontrast_txt" href="/u/2269863/Less-Wrong">Less Wrong</a>
</div>
```

- Title: first `b.xcontrast_txt` inside `#profile_top`.
- Author: first `a.xcontrast_txt[href^="/u/"]` inside `#profile_top`.
- Author URL: `https://www.fanfiction.net/u/<id>/<name>`.

### Metadata line

Selector: `#profile_top span.xgray.xcontrast_txt`

```html
<span class="xgray xcontrast_txt">
  Rated: <a ...>Fiction  T</a>
  - English - Drama/Humor
  -  Harry P., Hermione G.
  - Chapters: 122   - Words: 661,619
  - Reviews: <a ...>37,659</a>
  - Favs: 32,326 - Follows: 23,462
  - Updated: <span data-xutime="1426348782">3/14/2015</span>
  - Published: <span data-xutime="1267344759">2/28/2010</span>
  - Status: Complete - id: 5782108
</span>
```

Parsing strategy (based on FanFicFare's adapter):

1. Strip tags, producing a text string like:
   `Rated: Fiction T - English - Drama/Humor - Harry P., Hermione G. - Chapters: 122 - Words: 661,619 - Reviews: 37,659 - Favs: 32,326 - Follows: 23,462 - Updated: 3/14/2015 - Published: 2/28/2010 - Status: Complete - id: 5782108`
2. Split on ` - ` (space-dash-space).
3. Drop the first `Rated:` segment.
4. The next token is language; drop it.
5. The next token is genre if every `/`-separated piece is in the known FFN
   genre list (Adventure, Angst, Drama, Humor, Romance, Sci-Fi, etc.).
6. Remaining tokens are either `Key: value` pairs or character/pairing tokens.

### Fields

- `title`: from `#profile_top b.xcontrast_txt`.
- `author`: from `#profile_top a[href^="/u/"]`.
- `word_count`: `Words:` value, strip commas.
- `chapter_count`: from `Chapters:` value, or fall back to counting the
  `<select name="chapter"> option` elements.
- `created_date`: from the **last** `span[data-xutime]` (Unix epoch → ISO date).
- `updated_date`: from the **first** `span[data-xutime]` if more than one
  exists; otherwise same as `created_date`.
- `status`: `Completed` if `Status: Complete` appears, otherwise `In-Progress`.

### Tags (flat normalized list)

The same shape the app API produces (`Category1`, `Category2`, then
`CharacterNames`; see [ffn_app_api.md](ffn_app_api.md)), so a fic's tags do not
change with whichever source answered a refresh:

- The fandom, from the last link of the `#pre_story_links` breadcrumb
  (`Books > Harry Potter`). A crossover's breadcrumb joins both fandoms in one
  link, so it contributes none.
- Characters from the metadata line, as FFN abbreviates them (`Harry P.`).
  Pairings written `[A, B]` are also reported as `FicMetadata.pairings`
  (`A/B`); their members stay in the character list. FicHub's `characters`
  carries no brackets, so FicHub yields no FFN pairings.

Genres are recognised only so they are not mistaken for characters; they are
not tags, as the app API does not report them.

Example from the metadata line, on a story under `Books > Harry Potter`:

```text
Drama/Humor - Harry P., Hermione G.
```

Becomes:

```json
["Harry Potter", "Harry P.", "Hermione G."]
```

If the token were `[Harry P., Hermione G.]`, it would become `Harry P/Hermione G`.

## Error cases

- `Story Not Found`, `Unable to locate story`, or `Category for this story has been disabled`
  → 404.
- Cloudflare challenge page (`Just a moment...`) → retry/fallback with
  CloakBrowser; if it still fails, return 503.

## Chapter-by-chapter fetch (chapter text)

FFN has no full-story view, so text is fetched one chapter at a time.

- Chapter `n` lives at `/s/<id>/<n>/<slug>`; the text is `div#storytext`.
- Chapter titles come from the selected `<option>` of `select[name=chapter]`
  (`"2. Everything I Believe Is False"`, with the number prefix stripped). A
  single-chapter story has no select and uses the story title.
- Chapters 2..n are requested sequentially with a delay between requests
  (default 1s) to stay under Cloudflare's radar, and the crawl can be
  cancelled between chapters.
- Any failing chapter, including a Cloudflare challenge served with HTTP 200,
  aborts the whole fetch with a `FetchException`; a partial story is never built.

Fixture: `test/fixtures/ffn_5782108_ch2.html` (chapter 2 of the same story).
