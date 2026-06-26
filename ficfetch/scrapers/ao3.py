from __future__ import annotations

from bs4 import BeautifulSoup

from ficfetch.models import FicMetadata
from ficfetch.normalize import Site
from ficfetch.scrapers.common import iso_date, parse_int
from ficfetch.scrapers.fetch import crawl_one_bs4


def parse_ao3(html: str, canonical_url: str) -> FicMetadata:
    soup = BeautifulSoup(html, "lxml")

    title_el = soup.find("h2", class_="title heading")
    title = title_el.get_text(strip=True) if title_el else ""

    author_el = soup.find("a", rel="author")
    author = author_el.get_text(strip=True) if author_el else "Anonymous"

    word_count: int | None = None
    chapter_count: int | None = None
    created: str | None = None
    updated: str | None = None
    completed = False

    stats = soup.find("dl", class_="stats")
    if stats:
        for dt, dd in zip(stats.find_all("dt"), stats.find_all("dd")):
            label = dt.get_text(strip=True)
            value = dd.get_text(strip=True)

            if label.startswith("Words"):
                word_count = parse_int(value)
            elif label.startswith("Chapters"):
                parts = value.split("/")
                chapter_count = parse_int(parts[0])
                completed = len(parts) == 2 and parts[0].strip() == parts[1].strip()
            elif label.startswith("Published"):
                created = iso_date(value)
                if updated is None:
                    updated = created
            elif label.startswith("Updated"):
                updated = iso_date(value)
            elif label.startswith("Completed"):
                updated = iso_date(value)

    tags = [a.get_text(strip=True) for a in soup.find_all("a", class_="tag")]

    desc_el = soup.find("blockquote", class_="userstuff")
    description = desc_el.get_text(" ", strip=True) if desc_el else None

    status = "Completed" if completed else "Ongoing"

    return FicMetadata(
        title=title,
        author=author,
        url=canonical_url,
        word_count=word_count,
        chapter_count=chapter_count,
        tags=tags,
        created_date=created,
        updated_date=updated,
        site=Site.AO3,
        status=status,
        description=description,
    )


async def fetch_ao3(url: str, session_token: str | None = None) -> FicMetadata:
    from ficfetch.normalize import normalize_url

    canonical_url, _ = normalize_url(url)
    headers = {}
    if session_token:
        headers["Cookie"] = f"_otwarchive_session={session_token}"
    soup = await crawl_one_bs4(canonical_url, headers=headers)
    return parse_ao3(str(soup), canonical_url)
