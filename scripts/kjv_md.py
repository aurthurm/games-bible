"""Parse the supplied KJV markdown without changing verse text."""

from __future__ import annotations

import re
from pathlib import Path

VerseKey = tuple[str, int, int]

_CHAPTER = re.compile(r"### Chapter (\d+)\s*$")
_VERSE = re.compile(r"(\d+)\.\s(.*)$")


def parse_kjv_markdown(path: Path) -> dict[VerseKey, str]:
    book: str | None = None
    chapter: int | None = None
    verses: dict[VerseKey, str] = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("## "):
            book = line[3:].strip()
            chapter = None
            continue
        chapter_match = _CHAPTER.match(line)
        if chapter_match:
            chapter = int(chapter_match.group(1))
            continue
        verse_match = _VERSE.match(line)
        if verse_match and book and chapter is not None:
            key = (book, chapter, int(verse_match.group(1)))
            if key in verses:
                raise ValueError(f"duplicate verse {key}")
            text = verse_match.group(2)
            if not text:
                raise ValueError(f"empty verse {key}")
            verses[key] = text
    return verses


def unique_span(text: str, phrase: str) -> tuple[int, int]:
    positions: list[int] = []
    start = 0
    while True:
        index = text.find(phrase, start)
        if index < 0:
            break
        before = text[index - 1] if index else " "
        after_index = index + len(phrase)
        after = text[after_index] if after_index < len(text) else " "
        if not before.isalnum() and not after.isalnum():
            positions.append(index)
        start = index + 1
    if len(positions) != 1:
        raise ValueError(f"{phrase!r} found {len(positions)} times in {text!r}")
    index = positions[0]
    return index, index + len(phrase)
