from fastapi import FastAPI, Header, HTTPException, Query

from ficfetch.normalize import normalize_url, Site
from ficfetch.scrapers.ao3 import fetch_ao3
from ficfetch.scrapers.fanfiction_net import fetch_fanfiction_net
from ficfetch.scrapers.siye import fetch_siye

app = FastAPI(title="FicFetch")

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
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc))

    fetcher = _FETCHERS[site]
    try:
        if site == Site.AO3:
            return await fetcher(canonical_url, session_token=x_ao3_session)
        return await fetcher(canonical_url)
    except ValueError as exc:
        raise HTTPException(status_code=404, detail=str(exc))
    except Exception as exc:
        raise HTTPException(status_code=503, detail=f"Fetch failed: {exc}")
