from __future__ import annotations

import re
from urllib.parse import urljoin

from bs4 import BeautifulSoup

from ficfetch.exceptions import ParseError, StoryNotFoundError
from ficfetch.models import FicMetadata
from ficfetch.normalize import Site
from ficfetch.scrapers.common import iso_date, parse_int
from ficfetch.scrapers.fetch import crawl_one_bs4


def _extract_sid(canonical_url: str) -> str:
    m = re.search(r"sid=(\d+)", canonical_url)
    if not m:
        raise StoryNotFoundError("SIYE canonical URL missing sid")
    return m.group(1)


def _story_labels(metatable) -> dict[str, str]:
    labels: dict[str, str] = {}
    for b in metatable.find_all("b"):
        text = b.get_text(strip=True)
        if not text.endswith(":"):
            continue
        key = text[:-1]
        value = ""
        nxt = b.next_sibling
        while nxt and getattr(nxt, "name", None) != "br":
            if isinstance(nxt, str):
                value += nxt
            elif nxt.name == "a":
                value += nxt.get_text(strip=True)
            nxt = nxt.next_sibling
        labels[key] = value.strip()
    return labels


def parse_siye(story_html: str, author_html: str, canonical_url: str) -> FicMetadata:
    story_soup = BeautifulSoup(story_html, "lxml")
    metatable = story_soup.find("table", {"width": "95%"})
    if not metatable:
        raise StoryNotFoundError("SIYE metadata table not found")

    title_el = metatable.find("h3")
    title = ""
    if title_el:
        title_node = title_el.find(string=True, recursive=False)
        if title_node:
            title = str(title_node).strip()

    author_el = metatable.find("a", href=re.compile(r"^viewuser\.php\?uid="))
    author = author_el.get_text(strip=True) if author_el else ""

    labels = _story_labels(metatable)
    category = labels.get("Category", "")
    characters = labels.get("Characters", "")
    genres = labels.get("Genres", "")
    warnings = labels.get("Warnings", "")
    description = labels.get("Summary", "")

    sid = _extract_sid(canonical_url)
    author_soup = BeautifulSoup(author_html, "lxml")
    title_a = author_soup.find("a", href=f"viewstory.php?sid={sid}")

    word_count: int | None = None
    chapter_count: int | None = None
    created: str | None = None
    updated: str | None = None
    completed: str | None = None

    if title_a:
        row = title_a.find_parent("tr")
        desc = row.find("div", class_="desc") if row else None
        if not desc and row:
            nxt = row.find_next_sibling("tr")
            if nxt:
                desc = nxt.find("div", class_="desc")
        if desc:
            text = desc.get_text(" ", strip=True).replace("\n", " ")
            for part in re.split(r"\s+-\s+", text):
                if ":" not in part:
                    continue
                key, value = part.split(":", 1)
                key = key.strip()
                value = value.strip()
                if key == "Words":
                    word_count = parse_int(value)
                elif key == "Chapters":
                    chapter_count = parse_int(value)
                elif key == "Published":
                    created = iso_date(value)
                elif key == "Updated":
                    updated = iso_date(value)
                elif key == "Completed":
                    completed = value

            if completed is None:
                m = re.search(r"Completed:\s*(\w+)", text)
                if m:
                    completed = m.group(1)

    if not chapter_count:
        chapter_links = story_soup.find_all(
            "a", href=re.compile(rf"viewstory\.php\?sid={sid}&chapter=\d+")
        )
        chapter_count = len(chapter_links) or 1

    status = "Completed" if completed == "Yes" else "Ongoing"

    tags: list[str] = []
    if category:
        tags.append(category)
    if genres:
        tags.extend(g.strip() for g in genres.split(",") if g.strip())
    if warnings and warnings.lower() != "none":
        tags.extend(w.strip() for w in warnings.split(",") if w.strip())
    if characters:
        tags.append(characters)

    return FicMetadata(
        title=title,
        author=author,
        url=canonical_url,
        word_count=word_count,
        chapter_count=chapter_count,
        tags=tags,
        created_date=created,
        updated_date=updated,
        site=Site.SIYE,
        status=status,
        description=description or None,
    )


async def fetch_siye(url: str) -> FicMetadata:
    from ficfetch.normalize import normalize_url

    canonical_url, _ = normalize_url(url)
    story_soup = await crawl_one_bs4(canonical_url)
    author_a = story_soup.find("a", href=re.compile(r"^viewuser\.php\?uid="))
    if not author_a:
        raise StoryNotFoundError("SIYE author link not found")
    author_url = urljoin(canonical_url, author_a["href"])
    author_soup = await crawl_one_bs4(author_url)
    return parse_siye(str(story_soup), str(author_soup), canonical_url)
