from __future__ import annotations

from bs4 import BeautifulSoup
from cloakbrowser import launch_async

from ficfetch.exceptions import FetchError

_BS4_TIMEOUT_MS = 15_000
_PLAYWRIGHT_TIMEOUT_MS = 30_000


async def _open_browser():
    return await launch_async()


async def crawl_one_bs4(url: str, headers: dict | None = None) -> BeautifulSoup:
    browser = await _open_browser()
    try:
        page = await browser.new_page()
        if headers:
            await page.set_extra_http_headers(headers)
        response = await page.goto(url, timeout=_BS4_TIMEOUT_MS)
        if response is None:
            raise FetchError(f"No response received from {url} (blocked, timed out, or transport error)")
        return BeautifulSoup(await page.content(), "lxml")
    finally:
        await browser.close()


async def crawl_one_playwright(url: str) -> str:
    browser = await _open_browser()
    try:
        page = await browser.new_page()
        response = await page.goto(url, timeout=_PLAYWRIGHT_TIMEOUT_MS)
        if response is None:
            raise FetchError(f"No response received from {url} (blocked, timed out, or transport error)")
        return await page.content()
    finally:
        await browser.close()
