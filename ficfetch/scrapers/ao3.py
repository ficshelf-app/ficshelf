from __future__ import annotations

import re

from bs4 import BeautifulSoup

from ficfetch.exceptions import AuthRequiredError, ParseError, StoryNotFoundError
from ficfetch.models import FicMetadata
from ficfetch.normalize import Site, normalize_url
from ficfetch.scrapers.common import iso_date, parse_int
from ficfetch.scrapers.fetch import crawl_one_bs4


_TOKEN_RE = re.compile(r"^[A-Za-z0-9_-]+$")


def parse_ao3(html: str, canonical_url: str) -> FicMetadata:
    soup = BeautifulSoup(html, "lxml")
    text = soup.get_text(" ", strip=True)

    if "This work is only available to registered users of the Archive." in text:
        raise AuthRequiredError("AO3 work requires authentication")
    if soup.find("form", id="new_user_session") and "restricted" in text.lower():
        raise AuthRequiredError("AO3 work requires authentication")

    title_el = soup.find("h2", class_="title heading")
    title = title_el.get_text(strip=True) if title_el else ""

    author_el = soup.find("a", rel="author")
    author = author_el.get_text(strip=True) if author_el else "Anonymous"

    if not title_el and not soup.find("dl", class_="stats"):
        raise StoryNotFoundError("AO3 work not found")
    if not title:
        raise ParseError("AO3 title missing")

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

    desc_el = soup.select_one("div.summary blockquote.userstuff")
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
    canonical_url, _ = normalize_url(url)
    headers = {}
    if session_token is not None:
        if not _TOKEN_RE.match(session_token):
            raise ValueError("Invalid AO3 session token")
        headers["Cookie"] = f"_otwarchive_session={session_token}"
    soup = await crawl_one_bs4(canonical_url, headers=headers)
    return parse_ao3(str(soup), canonical_url)
