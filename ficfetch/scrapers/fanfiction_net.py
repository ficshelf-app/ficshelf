from __future__ import annotations

import re

from bs4 import BeautifulSoup

from ficfetch.exceptions import ParseError, StoryNotFoundError
from ficfetch.models import FicMetadata
from ficfetch.normalize import Site
from ficfetch.scrapers.common import iso_from_timestamp, parse_int
from ficfetch.scrapers.fetch import crawl_one_playwright

FFN_GENRES = {
    "Adventure", "Angst", "Crime", "Drama", "Family", "Fantasy",
    "Friendship", "General", "Horror", "Humor", "Hurt-Comfort",
    "Mystery", "Parody", "Poetry", "Romance", "Sci-Fi", "Spiritual",
    "Supernatural", "Suspense", "Tragedy", "Western",
}


def parse_fanfiction_net(html: str, canonical_url: str) -> FicMetadata:
    soup = BeautifulSoup(html, "lxml")
    profile = soup.find("div", id="profile_top")
    if not profile:
        raise StoryNotFoundError("FanFiction.net profile_top not found")

    title_el = profile.find("b", class_="xcontrast_txt")
    title = title_el.get_text(strip=True) if title_el else ""

    author_el = profile.find("a", class_="xcontrast_txt", href=re.compile(r"^/u/"))
    author = author_el.get_text(strip=True) if author_el else ""

    chapter_select = soup.find("select", {"name": "chapter"})
    chapter_count = len(chapter_select.find_all("option")) if chapter_select else 1

    gray = profile.find("span", class_="xgray xcontrast_txt")
    metatext = gray.get_text(" ", strip=True) if gray else ""
    metatext = metatext.replace("Hurt/Comfort", "Hurt-Comfort")
    status = "Completed" if "Status: Complete" in metatext else "Ongoing"

    parts = re.split(r"\s+-\s+", metatext)
    if parts and parts[0].startswith("Rated:"):
        parts.pop(0)
    if parts:
        parts.pop(0)  # language

    genres: list[str] = []
    if parts:
        candidates = parts[0].split("/")
        if all(c.strip() in FFN_GENRES for c in candidates):
            genres = [c.strip() for c in candidates]
            parts.pop(0)

    date_spans = soup.find_all("span", {"data-xutime": re.compile(r"^\d+$")})
    updated = iso_from_timestamp(date_spans[0]["data-xutime"]) if len(date_spans) > 0 else None
    created = iso_from_timestamp(date_spans[-1]["data-xutime"]) if len(date_spans) > 0 else None

    word_count: int | None = None
    chars_ships: list[str] = []
    for token in parts:
        if ":" in token:
            key, value = token.split(":", 1)
            key = key.strip()
            value = value.strip()
            if key == "Words":
                word_count = parse_int(value)
            continue
        chars_ships.append(token.strip())

    tags: list[str] = list(genres)
    if chars_ships:
        full_text = " - ".join(chars_ships)
        tmp = full_text
        while "[" in tmp:
            start = tmp.index("[") + 1
            end = tmp.index("]")
            tags.append(tmp[start:end].replace(", ", "/"))
            tmp = tmp[end + 1:]
        rest = full_text.replace("[", "").replace("]", "")
        for item in rest.split(","):
            item = item.strip()
            if item:
                tags.append(item)

    desc_el = profile.find("div", style=lambda v: v and "margin-top:2px" in v)
    description = desc_el.get_text(" ", strip=True) if desc_el else None

    return FicMetadata(
        title=title,
        author=author,
        url=canonical_url,
        word_count=word_count,
        chapter_count=chapter_count,
        tags=tags,
        created_date=created,
        updated_date=updated,
        site=Site.FANFICTION_NET,
        status=status,
        description=description,
    )


async def fetch_fanfiction_net(url: str) -> FicMetadata:
    from ficfetch.normalize import normalize_url
    canonical_url, _ = normalize_url(url)
    html = await crawl_one_playwright(canonical_url)
    return parse_fanfiction_net(html, canonical_url)
