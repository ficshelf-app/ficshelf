from pathlib import Path

from ficfetch.scrapers.ao3 import fetch_ao3, parse_ao3

FIXTURE = Path(__file__).parent / "fixtures" / "ao3_16957743.html"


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


def test_fetch_ao3(monkeypatch):
    html = FIXTURE.read_text(encoding="utf-8")

    async def fake_crawl(url, headers=None):
        from bs4 import BeautifulSoup

        return BeautifulSoup(html, "lxml")

    monkeypatch.setattr("ficfetch.scrapers.ao3.crawl_one_bs4", fake_crawl)

    import asyncio

    meta = asyncio.run(
        fetch_ao3(
            "https://archiveofourown.org/works/16957743",
            session_token="secret",
        )
    )
    assert meta.title == "for as long as you need us"
    assert meta.url == "https://archiveofourown.org/works/16957743"
