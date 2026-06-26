import logging
import urllib.parse

from fastapi import FastAPI, Header, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware

from ficfetch.exceptions import (
    AuthRequiredError,
    FetchError,
    ParseError,
    StoryNotFoundError,
    UnsupportedUrlError,
)
from ficfetch.normalize import Site, normalize_url
from ficfetch.scrapers.ao3 import fetch_ao3, validate_session_token
from ficfetch.scrapers.fanfiction_net import fetch_fanfiction_net
from ficfetch.scrapers.siye import fetch_siye

app = FastAPI(title="FicFetch")
app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "https://ficshelf.app",
        "https://www.ficshelf.app",
	"https://*.ficshelf.pages.dev",
    ],
    allow_origin_regex=r"^https?://(localhost|127\.0\.0\.1)(:\d+)?$",
    allow_methods=["GET"],
    allow_headers=["X-AO3-Session"],
)
logger = logging.getLogger("ficfetch")

_FETCHERS = {
    Site.AO3: fetch_ao3,
    Site.FANFICTION_NET: fetch_fanfiction_net,
    Site.SIYE: fetch_siye,
}


@app.get("/metadata")
async def metadata(
    url: str | None = Query(None, description="Fanfiction URL to scrape"),
    x_ao3_session: str | None = Header(None, alias="X-AO3-Session"),
):
    if not url:
        raise HTTPException(status_code=400, detail="URL query parameter is required")

    try:
        canonical_url, site = normalize_url(url)
    except UnsupportedUrlError as exc:
        raise HTTPException(status_code=400, detail=str(exc))

    if x_ao3_session is not None and site == Site.AO3:
        x_ao3_session = urllib.parse.unquote(x_ao3_session)
        if not validate_session_token(x_ao3_session):
            raise HTTPException(status_code=400, detail="Invalid AO3 session token")

    fetcher = _FETCHERS[site]
    try:
        if site == Site.AO3:
            return await fetcher(canonical_url, session_token=x_ao3_session)
        return await fetcher(canonical_url)
    except AuthRequiredError as exc:
        logger.warning("Auth required for %s: %s", canonical_url, exc)
        raise HTTPException(status_code=401, detail=str(exc))
    except StoryNotFoundError as exc:
        logger.warning("Story not found for %s: %s", canonical_url, exc)
        raise HTTPException(status_code=404, detail=str(exc))
    except ParseError as exc:
        logger.error("Parse error for %s: %s", canonical_url, exc)
        raise HTTPException(status_code=422, detail=str(exc))
    except FetchError as exc:
        logger.warning("Fetch failed for %s: %s", canonical_url, exc)
        raise HTTPException(status_code=503, detail=f"Upstream fetch failed: {exc}")
    except Exception as exc:
        logger.exception("Unexpected error fetching %s", canonical_url)
        raise HTTPException(status_code=503, detail=f"Upstream fetch failed for {canonical_url}: {type(exc).__name__}")
