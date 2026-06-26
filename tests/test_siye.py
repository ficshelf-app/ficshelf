import asyncio
from pathlib import Path

from bs4 import BeautifulSoup

from ficfetch.scrapers.siye import fetch_siye, parse_siye

STORY = Path(__file__).parent / "fixtures" / "siye_130812.html"
AUTHOR = Path(__file__).parent / "fixtures" / "siye_author_130812.html"


def test_parse_siye():
    meta = parse_siye(
        STORY.read_text(encoding="utf-8"),
        AUTHOR.read_text(encoding="utf-8"),
        "https://siye.co.uk/viewstory.php?sid=130812",
    )
    assert meta.title == "What the Room Required"
    assert meta.author == "Gin110881"
    assert meta.word_count == 2192
    assert meta.chapter_count == 1
    assert meta.created_date == "2026-02-20"
    assert meta.updated_date == "2026-02-20"
    assert meta.site == "siye"
    assert meta.status == "Completed"
    assert "Romance" in meta.tags


def test_fetch_siye(monkeypatch):
    story_html = STORY.read_text(encoding="utf-8")
    author_html = AUTHOR.read_text(encoding="utf-8")
    crawled = []

    async def fake_crawl(url, headers=None):
        crawled.append(url)
        if "viewuser.php" in url:
            return BeautifulSoup(author_html, "lxml")
        return BeautifulSoup(story_html, "lxml")

    monkeypatch.setattr("ficfetch.scrapers.siye.crawl_one_bs4", fake_crawl)

    meta = asyncio.run(fetch_siye("https://siye.co.uk/viewstory.php?sid=130812"))
    assert meta.title == "What the Room Required"
    assert meta.url == "https://siye.co.uk/viewstory.php?sid=130812"
    assert any("viewstory.php?sid=130812" in u for u in crawled)
    assert any("viewuser.php" in u for u in crawled)
