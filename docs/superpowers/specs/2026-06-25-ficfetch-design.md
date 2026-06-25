# FicFetch — Fanfiction metadata API design

## Goal

A small FastAPI service with a single endpoint that takes a fanfiction URL and
returns normalized metadata for works on **AO3**, **FanFiction.net**, and
**SIYE (Sink Into Your Eyes)**.

## Decisions made

- **HTTP form:** single endpoint `GET /metadata?url=<fic_url>`.
- **AO3 auth:** per-request custom header `X-AO3-Session: <session_cookie_value>`.
- **Anti-bot for FanFiction.net:** CloakBrowser through Crawlee's
  `PlaywrightCrawler`, exactly as in the CloakBrowser/Crawlee example.
- **Static sites (AO3, SIYE):** Crawlee's `BeautifulSoupCrawler`.
- **Date format:** unified ISO 8601 format.
- **Tags:** flat normalized list.
- **Extra response fields:** `site`, `status` (`Completed`/`Ongoing`), and
  `description` (summary).

## Dependencies

- `fastapi` / `uvicorn[standard]`
- `crawlee[all]` (covers `BeautifulSoupCrawler`, `PlaywrightCrawler`,
  `Request`)
- `cloakbrowser`
- `beautifulsoup4` / `lxml` (pulled in by Crawlee)
- `pydantic`

## Architecture

```
┌─────────────┐     GET /metadata?url=...
│   FastAPI   │ ──────────────────────────────┐
└─────────────┘                               │
       │                                      ▼
       │                         ┌─────────────────────┐
       │                         │  URL normalizer     │
       │                         │  (detect site + id) │
       │                         └─────────────────────┘
       │                                      │
       │          ┌───────────────────────────┼───────────────────────────┐
          │          ▼                           ▼                           ▼
       │   AO3/SIYE scraper             FanFiction.net scraper
       │   BeautifulSoupCrawler         PlaywrightCrawler + CloakBrowserPlugin
       │          │                           │
       │          └───────────┬───────────────┘
       │                      ▼
       │            Common metadata normalizer
       │                      │
       │                      ▼
       │            JSON response (Pydantic model)
```

## Endpoint

### Request

```http
GET /metadata?url=https://archiveofourown.org/works/16957743
X-AO3-Session: <optional AO3 session cookie>
```

### Response (200)

```json
{
  "title": "for as long as you need us",
  "author": "ballerinaroy",
  "url": "https://archiveofourown.org/works/16957743",
  "word_count": 5873,
  "chapter_count": 1,
  "tags": [
    "Teen And Up Audiences",
    "Major Character Death",
    "F/M",
    "Multi",
    "Harry Potter - J. K. Rowling",
    "Hermione Granger/Harry Potter/Ron Weasley",
    "Harry Potter/Ginny Weasley",
    "Angelina Johnson/George Weasley",
    "Harry Potter",
    "Ron Weasley",
    "Hermione Granger",
    "George Weasley",
    "Ginny Weasley",
    "The Deathly Hallows",
    "Not Epilogue Compliant",
    "Plot Twists",
    "Angst",
    "Hurt/Comfort"
  ],
  "created_date": "2018-12-12",
  "updated_date": "2018-12-12",
  "site": "ao3",
  "status": "Completed",
  "description": "..."
}
```

### Errors

- `400 Bad Request` — missing or unsupported URL.
- `401 Unauthorized` — AO3 work requires login and `X-AO3-Session` is missing/invalid.
- `404 Not Found` — story does not exist or was removed.
- `422 Unprocessable Entity` — URL recognized but parsing failed.
- `503 Service Unavailable` — bot protection could not be bypassed.

## Site-specific fetchers

| Site | Crawler | Why |
|------|---------|-----|
| AO3 | `BeautifulSoupCrawler` | Static HTML, cookie auth for restricted works. |
| SIYE | `BeautifulSoupCrawler` | Static HTML, needs story page + author page for word count/dates. |
| FanFiction.net | `PlaywrightCrawler` + `CloakBrowserPlugin` | Cloudflare challenge; needs real browser. |

### CloakBrowser integration

Use the plugin from the CloakBrowser example:

```python
from cloakbrowser.config import IGNORE_DEFAULT_ARGS, get_default_stealth_args
from cloakbrowser.download import ensure_binary
from crawlee.browsers import BrowserPool, PlaywrightBrowserPlugin
from crawlee.crawlers import PlaywrightCrawler, PlaywrightCrawlingContext
from typing_extensions import override

class CloakBrowserPlugin(PlaywrightBrowserPlugin):
    @override
    async def new_browser(self):
        binary_path = ensure_binary()
        stealth_args = get_default_stealth_args()
        launch_options = dict(self._browser_launch_options)
        launch_options.pop('executable_path', None)
        launch_options.pop('chromium_sandbox', None)
        existing_args = list(launch_options.pop('args', []))
        launch_options['args'] = [*existing_args, *stealth_args]
        return PlaywrightBrowserController(
            browser=await self._playwright.chromium.launch(
                executable_path=binary_path,
                ignore_default_args=IGNORE_DEFAULT_ARGS,
                **launch_options,
            ),
            max_open_pages_per_browser=1,
            header_generator=None,
        )
```

The FFN scraper will instantiate:

```python
BrowserPool(plugins=[CloakBrowserPlugin()])
```

and pass it to `PlaywrightCrawler(browser_pool=...)`.

## Parsing summary

Detailed selectors and sample HTML are saved in:

- `docs/specs/ao3.md`
- `docs/specs/fanfiction_net.md`
- `docs/specs/siye.md`

### Normalization rules

- **URL canonicalization**
  - AO3 mirrors → `https://archiveofourown.org/works/<id>`
  - FFN `m.` / `www.` → `https://www.fanfiction.net/s/<id>/1/<slug>`
  - SIYE `www.` → `https://siye.co.uk/viewstory.php?sid=<id>`

- **Tags**
  - AO3: collect `a.tag` from all tag categories.
  - FFN: split metadata line; genres + characters/pairings; convert
    `[A, B]` to `A/B`.
  - SIYE: category + genres + warnings + characters string.

- **Dates**
  - AO3: `Published:` / `Updated:` already ISO-ish, output `YYYY-MM-DD`.
  - FFN: read `span[data-xutime]` Unix timestamps, convert to `YYYY-MM-DD`.
  - SIYE: parse `YYYY.MM.DD` from author page, output `YYYY-MM-DD`.

- **Status**
  - `Completed` if site reports complete.
  - Otherwise `Ongoing`.

- **Numbers**
  - Strip commas and whitespace; output integers or `null` if missing.

## Project layout

```
ficfetch/
├── main.py                 # FastAPI app, /metadata endpoint
├── scrapers/
│   ├── __init__.py
│   ├── common.py           # URL normalizer, metadata model, date helpers
│   ├── ao3.py              # AO3 BeautifulSoupCrawler scraper
│   ├── fanfiction_net.py   # FFN PlaywrightCrawler + CloakBrowser scraper
│   └── siye.py             # SIYE BeautifulSoupCrawler scraper
├── docs/
│   ├── specs/ao3.md
│   ├── specs/fanfiction_net.md
│   ├── specs/siye.md
│   └── research/bot_bypass.md
├── pyproject.toml
└── README.md
```

## Out of scope (MVP)

- Batch URL fetching.
- Caching / rate limiting.
- Automatic AO3 login (username/password). Only session-cookie auth.
- FanFiction.net cover images or full chapter text.
- Proxy configuration beyond what CloakBrowser supports natively.

## Risks

- CloakBrowser free binary may degrade over time; Pro key may be needed.
- Site HTML changes will require selector updates.
- SIYE requires two requests (story + author page), making it the slowest.

## Next step

After your approval, write a detailed implementation plan.
