# FicFetch review plan

Use this plan to review and validate the FicFetch codebase.

## Stack summary

- **Language:** Python 3.10+ (developed on Python 3.14.2)
- **Web framework:** FastAPI + Uvicorn
- **HTTP / browser crawling:** Crawlee Python
  - `BeautifulSoupCrawler` for AO3 and SIYE
  - `PlaywrightCrawler` + `CloakBrowser` plugin for FanFiction.net
- **HTML parsing:** BeautifulSoup4 (`lxml` parser)
- **Data validation:** Pydantic v2
- **Testing:** pytest + `fastapi.testclient.TestClient`
- **Environment:** project virtual environment at `.venv/`

## Architecture summary

- `GET /metadata?url=<fanfiction_url>` is the only endpoint.
- `ficfetch/normalize.py` detects the site and returns a canonical URL + site tag.
- `ficfetch/scrapers/{ao3,fanfiction_net,siye}.py` each expose:
  - a `parse_*()` function that works on saved HTML fixtures
  - an async `fetch_*()` function that uses Crawlee to retrieve pages
- `ficfetch/scrapers/fetch.py` provides the Crawlee wrappers, including the
  `CloakBrowserPlugin` used for FanFiction.net.
- `ficfetch/exceptions.py` defines typed errors that `ficfetch/main.py` maps to
  HTTP status codes (`400`, `401`, `404`, `422`, `503`).
- `FicMetadata` (Pydantic) is the uniform response model across all sites.

## Quick validation

```bash
# Activate the project venv and install in editable mode
python3 -m venv .venv
.venv/bin/pip install -e ".[dev]"

# Run the test suite
.venv/bin/python -m pytest tests/ -v
```

Expected: **23 passed, 1 warning** (the warning is a FastAPI/Starlette deprecation
about `httpx` and is pre-existing).

## Things to check

### 1. Correctness of metadata extraction

For each supported site, verify that the parser extracts the documented fields
from real HTML. Fixture HTML is in `tests/fixtures/`.

- **AO3** (`ficfetch/scrapers/ao3.py`)
  - Title, author, word count, chapter count, published/updated dates.
  - Flat tag list from all tag categories.
  - Description from `div.summary blockquote.userstuff`.
  - Handles one-shot vs. multi-chapter works.
  - Detects restricted works and missing works.

- **FanFiction.net** (`ficfetch/scrapers/fanfiction_net.py`)
  - Title, author, word count, chapter count.
  - Dates from `span[data-xutime]` Unix timestamps.
  - Genres and character/pairing tags, with `[A, B]` → `A/B` normalization.
  - Status (`Completed` vs `Ongoing`).

- **SIYE** (`ficfetch/scrapers/siye.py`)
  - Title and author from the story page.
  - Word count, chapter count, dates from the author page `div.desc`.
  - Tags from category, genres, warnings, characters.
  - Graceful fallback if the author page description block is missing.

### 2. URL normalization

- AO3 mirrors (`archiveofourown.com`, `archiveofourown.net`, `ao3.org`, etc.)
  normalize to `archiveofourown.org`.
- FanFiction.net `www.` and `m.` normalize to `www.fanfiction.net`.
- SIYE `www.` normalizes to `siye.co.uk`.
- Unsupported URLs raise `UnsupportedUrlError` → HTTP 400.

### 3. Authentication and security

- The API accepts AO3 session tokens via the `X-AO3-Session` header.
- The endpoint validates the token format before embedding it in a cookie.
- Invalid tokens return HTTP 400, not a failed AO3 request.
- Restricted AO3 works without a valid token return HTTP 401.
- Check that the cookie header cannot be abused via `;` or newlines in the token.

### 4. Error handling and HTTP status codes

Verify that `ficfetch/main.py` maps exceptions correctly:

- `UnsupportedUrlError` → `400`
- `AuthRequiredError` → `401`
- `StoryNotFoundError` → `404`
- `ParseError` → `422`
- Unexpected fetch failures → `503`

Check that error responses include a clear `detail` string and that the server
logs the original exception.

### 5. FanFiction.net anti-bot path

- `ficfetch/scrapers/fetch.py` uses `CloakBrowserPlugin` with the patched
  Chromium binary from `cloakbrowser`.
- The Playwright crawler has a `navigation_timeout` (30s by default).
- `fetch_fanfiction_net` is wired to the `/metadata` endpoint for FFN URLs.

Note: live FFN fetching requires CloakBrowser to download a ~200 MB patched
Chromium binary on first run. Automated tests monkeypatch the browser fetch.

### 6. Crawler timeouts

- `crawl_one_bs4` should have a `navigation_timeout` (15s by default).
- `crawl_one_playwright` should have a `navigation_timeout` (30s by default).
- Verify that slow or unresponsive targets do not block the endpoint forever.

### 7. Test quality

- Tests use real HTML fixtures, not fully mocked HTML strings.
- Fetcher tests monkeypatch `crawl_one_bs4` / `crawl_one_playwright` and verify
  the right URLs and headers are passed.
- Edge cases covered: missing URL, unsupported URL, invalid AO3 session,
  restricted AO3 work, story not found.
- Happy-path endpoint test verifies JSON shape and status 200.

### 8. Response contract

A successful response must contain at least:

```json
{
  "title": "...",
  "author": "...",
  "url": "<canonical url>",
  "word_count": 12345,
  "chapter_count": 12,
  "tags": ["..."],
  "created_date": "YYYY-MM-DD",
  "updated_date": "YYYY-MM-DD",
  "site": "ao3 | fanfiction_net | siye",
  "status": "Completed | Ongoing",
  "description": "..."
}
```

Dates must be ISO 8601 (`YYYY-MM-DD`). `word_count` and `chapter_count` may be
`null` for sites that do not expose them.

### 9. Manual smoke tests

```bash
# Start the server
.venv/bin/uvicorn ficfetch.main:app --reload --port 8000

# AO3 public work
curl "http://127.0.0.1:8000/metadata?url=https://archiveofourown.org/works/16957743"

# FanFiction.net (requires CloakBrowser binary download on first run)
curl "http://127.0.0.1:8000/metadata?url=https://www.fanfiction.net/s/5782108/1/"

# SIYE
curl "http://127.0.0.1:8000/metadata?url=https://siye.co.uk/viewstory.php?sid=130812"

# Restricted AO3 work (replace with your own session value)
curl -H "X-AO3-Session: <session_value>" \
  "http://127.0.0.1:8000/metadata?url=https://archiveofourown.org/works/<private_work_id>"
```

### 10. Documentation

- `README.md` should explain install, run, usage, and error codes.
- `docs/specs/{ao3,fanfiction_net,siye}.md` should match the implemented
  selectors.
- The design spec and implementation plan should be consistent with the code.

## Known limitations

- No batch endpoint; one URL per request.
- No caching or rate limiting.
- AO3 restricted-work detection depends on AO3’s literal logged-out message.
- SIYE requires two page fetches, so it is the slowest site.
- The FastAPI test warning about `httpx` is pre-existing and harmless.

## Sign-off checklist

- [ ] `pytest` passes: 23 passed, 1 warning.
- [ ] Code review covers all three scrapers, `main.py`, `normalize.py`, and
      `exceptions.py`.
- [ ] Security review of `X-AO3-Session` handling is complete.
- [ ] Manual smoke test against at least one live URL succeeds for each site
      (or the reason for skipping is documented).
- [ ] README and spec docs are accurate.
