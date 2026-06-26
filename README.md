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

FanFiction.net uses CloakBrowser via Crawlee's PlaywrightCrawler. The first
run downloads a patched Chromium binary.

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
