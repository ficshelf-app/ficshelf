from __future__ import annotations

from datetime import timedelta

from bs4 import BeautifulSoup
from crawlee import Request
from crawlee.crawlers import BeautifulSoupCrawler, BeautifulSoupCrawlingContext
from crawlee.crawlers import PlaywrightCrawler, PlaywrightCrawlingContext
from crawlee.browsers import BrowserPool, PlaywrightBrowserController, PlaywrightBrowserPlugin
from cloakbrowser.config import IGNORE_DEFAULT_ARGS, get_default_stealth_args
from cloakbrowser.download import ensure_binary
from typing_extensions import override


async def crawl_one_bs4(url: str, headers: dict | None = None) -> BeautifulSoup:
    result: dict = {}
    crawler = BeautifulSoupCrawler(
        max_requests_per_crawl=1,
        request_handler_timeout=timedelta(seconds=15),
    )

    @crawler.router.default_handler
    async def handler(context: BeautifulSoupCrawlingContext) -> None:
        result["soup"] = context.soup

    req = Request.from_url(url, headers=headers or {})
    await crawler.run([req])
    return result["soup"]


class CloakBrowserPlugin(PlaywrightBrowserPlugin):
    @override
    async def new_browser(self) -> PlaywrightBrowserController:
        if not self._playwright:
            raise RuntimeError("Playwright browser plugin is not initialized.")

        binary_path = ensure_binary()
        stealth_args = get_default_stealth_args()

        launch_options = dict(self._browser_launch_options)
        launch_options.pop("executable_path", None)
        launch_options.pop("chromium_sandbox", None)
        existing_args = list(launch_options.pop("args", []))
        launch_options["args"] = [*existing_args, *stealth_args]

        return PlaywrightBrowserController(
            browser=await self._playwright.chromium.launch(
                executable_path=binary_path,
                ignore_default_args=IGNORE_DEFAULT_ARGS,
                **launch_options,
            ),
            max_open_pages_per_browser=1,
            header_generator=None,
        )


async def crawl_one_playwright(url: str) -> str:
    result: dict = {}
    crawler = PlaywrightCrawler(
        max_requests_per_crawl=1,
        navigation_timeout=timedelta(seconds=30),
        request_handler_timeout=timedelta(seconds=30),
        browser_pool=BrowserPool(plugins=[CloakBrowserPlugin()]),
    )

    @crawler.router.default_handler
    async def handler(context: PlaywrightCrawlingContext) -> None:
        result["html"] = await context.page.content()

    await crawler.run([url])
    return result["html"]
