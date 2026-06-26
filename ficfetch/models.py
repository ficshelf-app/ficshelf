from typing import Literal

from pydantic import BaseModel

from ficfetch.normalize import Site


class FicMetadata(BaseModel):
    title: str
    author: str
    url: str
    word_count: int | None
    chapter_count: int | None
    tags: list[str]
    created_date: str | None
    updated_date: str | None
    site: Site
    status: Literal["Completed", "Ongoing"]
    description: str | None = None