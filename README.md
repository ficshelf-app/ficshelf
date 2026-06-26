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
