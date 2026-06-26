# FicFetch

A small FastAPI service that fetches fanfiction metadata from AO3,
FanFiction.net, and SIYE.

## Run

```bash
python -m pip install -e ".[dev]"
uvicorn ficfetch.main:app --reload
```

## Usage

```bash
curl "http://127.0.0.1:8000/metadata?url=https://archiveofourown.org/works/16957743"
```

For restricted AO3 works, pass your session cookie:

```bash
curl -H "X-AO3-Session: <your_session_value>" \
  "http://127.0.0.1:8000/metadata?url=https://archiveofourown.org/works/12345"
```

All sites fetch through CloakBrowser. The first run downloads a patched
Chromium binary.

## Responses and errors

A successful call returns `200 OK` with JSON metadata:

```json
{
  "title": "...",
  "author": "...",
  "url": "...",
  "word_count": 1234,
  "chapter_count": 1,
  "tags": [...],
  "created_date": "YYYY-MM-DD",
  "updated_date": "YYYY-MM-DD",
  "site": "ao3|fanfiction_net|siye",
  "status": "Completed|Ongoing",
  "description": "..."
}
```

Error responses:

| Status | Meaning |
|--------|---------|
| `400` | Missing URL, unsupported/malformed URL, or invalid `X-AO3-Session` token. |
| `401` | AO3 work requires authentication (restricted work or invalid session). |
| `404` | Story not found on the target site. |
| `422` | Page fetched but metadata could not be parsed. |
| `503` | Fetch blocked by the target site or another fetch failure. |

## Consume from other projects

The API is a single `GET /metadata` endpoint. Any HTTP client works. The
examples below assume the server is running at `http://127.0.0.1:8000`.

### Python (stdlib only)

```python
import json
import urllib.error
import urllib.parse
import urllib.request

FICFETCH_URL = "http://127.0.0.1:8000/metadata"
STORY_URL = "https://archiveofourown.org/works/16957743"

def fetch_metadata(story_url: str, ao3_session: str | None = None) -> dict:
    headers = {}
    if ao3_session:
        headers["X-AO3-Session"] = ao3_session
    full = f"{FICFETCH_URL}?url={urllib.parse.quote(story_url, safe='')}"
    req = urllib.request.Request(full, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=60) as resp:
            return json.loads(resp.read())
    except urllib.error.HTTPError as exc:
        detail = exc.read().decode("utf-8", errors="replace")
        # 400/401/404/422/503 — see table above for meaning.
        raise RuntimeError(f"FicFetch {exc.code}: {detail}") from exc

meta = fetch_metadata(STORY_URL)
print(meta["title"], meta["author"], meta["word_count"])

# Restricted AO3 work:
meta = fetch_metadata(
    "https://archiveofourown.org/works/12345",
    ao3_session="<your _otwarchive_session cookie value>",
)
```

### Python with httpx

```python
import httpx

resp = httpx.get(
    "http://127.0.0.1:8000/metadata",
    params={"url": "https://www.fanfiction.net/s/5782108/1/"},
    timeout=60,
)
resp.raise_for_status()
meta = resp.json()
```

### cURL

```bash
curl "http://127.0.0.1:8000/metadata?url=https://siye.co.uk/viewstory.php?sid=130812"
```

### Response schema

`200 OK` returns a JSON object with these fields:

| Field | Type | Notes |
|-------|------|-------|
| `title` | string | |
| `author` | string | `"Anonymous"` if AO3 has no author link. |
| `url` | string | Canonical URL on the source site. |
| `word_count` | integer \| null | `null` when the site does not expose it. |
| `chapter_count` | integer \| null | |
| `tags` | string[] | Flat list from all tag categories the site provides. |
| `created_date` | string \| null | ISO 8601 (`YYYY-MM-DD`). |
| `updated_date` | string \| null | ISO 8601. |
| `site` | `"ao3"` \| `"fanfiction_net"` \| `"siye"` | |
| `status` | `"Completed"` \| `"Ongoing"` | |
| `description` | string \| null | |

Dates are always ISO 8601 (`YYYY-MM-DD`) when present. Treat `word_count` and
`chapter_count` as nullable; the spec docs note which sites omit them.

### Timeout and retries

The server enforces a 15s navigation timeout for AO3 and SIYE fetches, and
30s for FanFiction.net. Recommend a client-side timeout of at least 60s to
absorb slow targets. `503` indicates the target blocked or failed the
fetch; retry with backoff is reasonable for `503` only. Do not retry
`400`/`401`/`404`/`422` — they are deterministic.
