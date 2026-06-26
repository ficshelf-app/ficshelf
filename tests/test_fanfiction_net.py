import asyncio
from pathlib import Path

from ficfetch.scrapers.fanfiction_net import fetch_fanfiction_net, parse_fanfiction_net

FIXTURE = Path(__file__).parent / "fixtures" / "ffn_5782108.html"


def test_parse_fanfiction_net():
    html = FIXTURE.read_text(encoding="utf-8")
    meta = parse_fanfiction_net(html, "https://www.fanfiction.net/s/5782108/1/")
    assert meta.title == "Harry Potter and the Methods of Rationality"
    assert meta.author == "Less Wrong"
    assert meta.word_count == 661619
    assert meta.chapter_count == 122
    assert meta.created_date == "2010-02-28"
    assert meta.updated_date == "2015-03-14"
    assert meta.site == "fanfiction_net"
    assert meta.status == "Completed"
    assert "Drama" in meta.tags
    assert "Humor" in meta.tags


def test_fetch_fanfiction_net(monkeypatch):
    html = FIXTURE.read_text(encoding="utf-8")
    crawled = {}

    async def fake_crawl(url):
        crawled["url"] = url
        return html

    monkeypatch.setattr("ficfetch.scrapers.fanfiction_net.crawl_one_playwright", fake_crawl)

    meta = asyncio.run(
        fetch_fanfiction_net(
            "https://www.fanfiction.net/s/5782108/1/Harry-Potter-and-the-Methods-of-Rationality"
        )
    )
    assert meta.title == "Harry Potter and the Methods of Rationality"
    assert meta.url == "https://www.fanfiction.net/s/5782108/1/Harry-Potter-and-the-Methods-of-Rationality"
    assert crawled["url"] == "https://www.fanfiction.net/s/5782108/1/Harry-Potter-and-the-Methods-of-Rationality"
