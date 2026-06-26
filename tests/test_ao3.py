import asyncio
from pathlib import Path

import pytest
from bs4 import BeautifulSoup

from ficfetch.exceptions import AuthRequiredError, StoryNotFoundError
from ficfetch.scrapers.ao3 import fetch_ao3, parse_ao3

FIXTURE = Path(__file__).parent / "fixtures" / "ao3_16957743.html"
RESTRICTED = Path(__file__).parent / "fixtures" / "ao3_restricted.html"


def test_parse_ao3():
    html = FIXTURE.read_text(encoding="utf-8")
    meta = parse_ao3(html, "https://archiveofourown.org/works/16957743")
    assert meta.title == "for as long as you need us"
    assert meta.author == "ballerinaroy"
    assert meta.word_count == 5873
    assert meta.chapter_count == 1
    assert meta.created_date == "2018-12-12"
    assert meta.updated_date == "2018-12-12"
    assert meta.site == "ao3"
    assert meta.status == "Completed"
    assert "Harry Potter/Ginny Weasley" in meta.tags
    assert "It’s always been the three of us" in (meta.description or "")


def test_parse_ao3_restricted():
    html = RESTRICTED.read_text(encoding="utf-8")
    with pytest.raises(AuthRequiredError):
        parse_ao3(html, "https://archiveofourown.org/works/12345")


def test_parse_ao3_not_found():
    html = "<html><body><p>Something went wrong</p></body></html>"
    with pytest.raises(StoryNotFoundError):
        parse_ao3(html, "https://archiveofourown.org/works/99999999")


def test_fetch_ao3(monkeypatch):
    html = FIXTURE.read_text(encoding="utf-8")
    captured = {}

    async def fake_crawl(url, headers=None):
        captured["url"] = url
        captured["headers"] = headers
        return BeautifulSoup(html, "lxml")

    monkeypatch.setattr("ficfetch.scrapers.ao3.crawl_one_bs4", fake_crawl)

    meta = asyncio.run(
        fetch_ao3(
            "https://archiveofourown.org/works/16957743",
            session_token="secret",
        )
    )
    assert meta.title == "for as long as you need us"
    assert meta.url == "https://archiveofourown.org/works/16957743"
    assert captured["headers"].get("Cookie") == "_otwarchive_session=secret"


def test_fetch_ao3_rejects_bad_token():
    with pytest.raises(ValueError):
        asyncio.run(
            fetch_ao3(
                "https://archiveofourown.org/works/16957743",
                session_token="bad token!",
            )
        )
