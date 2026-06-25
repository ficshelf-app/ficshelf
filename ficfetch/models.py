from typing import Literal

from pydantic import BaseModel


class FicMetadata(BaseModel):
    title: str
    author: str
    url: str
    word_count: int | None
    chapter_count: int | None
    tags: list[str]
    created_date: str | None
    updated_date: str | None
    site: Literal["ao3", "fanfiction_net", "siye"]
    status: Literal["Completed", "Ongoing"]
    description: str | None = None
