"""Bible Word Search (G12): word lists whose every word is named in the quoted KJV verse.

The phone builds the letter grid at play time from `words`, so an item carries no grid.
Every evidence text comes from the supplied KJV markdown, never from this file.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from pack_items import (  # noqa: E402
    cite_ref,
    forbid,
    item,
    no_duplicates,
    require_spread,
    validate_games,
)

SETTINGS = {1: (8, "easy"), 2: (10, "medium"), 3: (12, "hard")}

# (slug, what the words are, where they are named, difficulty, [(WORD, reference)], note)
THEMES = [
    ("sons-of-jacob", "sons of Jacob", "Genesis 35", 1,
     [("REUBEN", "Genesis 35:23"), ("SIMEON", "Genesis 35:23"), ("LEVI", "Genesis 35:23"),
      ("JUDAH", "Genesis 35:23"), ("DAN", "Genesis 35:25"), ("GAD", "Genesis 35:26")],
     "Six of the twelve sons of Jacob, listed by their mothers in Genesis 35."),
    ("apostles", "apostles of Jesus", "Matthew 10", 1,
     [("PETER", "Matthew 10:2"), ("JAMES", "Matthew 10:2"), ("JOHN", "Matthew 10:2"),
      ("PHILIP", "Matthew 10:3"), ("THOMAS", "Matthew 10:3")],
     "Matthew 10 names the twelve apostles in pairs."),
    ("minor-prophets", "prophets", "the first verse of their own books", 1,
     [("HOSEA", "Hosea 1:1"), ("JOEL", "Joel 1:1"), ("AMOS", "Amos 1:1"),
      ("JONAH", "Jonah 1:1"), ("MICAH", "Micah 1:1"), ("NAHUM", "Nahum 1:1")],
     "Each book of these six prophets opens with his name."),
    ("creation", "things made in the first week", "Genesis 1", 1,
     [("LIGHT", "Genesis 1:3"), ("GRASS", "Genesis 1:11"), ("STARS", "Genesis 1:16"),
      ("FOWL", "Genesis 1:20"), ("CATTLE", "Genesis 1:24")],
     "God made light on the first day, then plants, lights in the sky, birds and cattle."),
    ("ruth-family", "members of a family from Bethlehem", "Ruth", 2,
     [("ELIMELECH", "Ruth 1:2"), ("NAOMI", "Ruth 1:2"), ("MAHLON", "Ruth 1:2"),
      ("BOAZ", "Ruth 4:13"), ("OBED", "Ruth 4:17"), ("JESSE", "Ruth 4:17")],
     "The family of Elimelech and Naomi, and the line that leads from Boaz to David."),
    ("kings", "kings who ruled Israel or Judah", "Samuel and Kings", 2,
     [("SAUL", "1 Samuel 9:2"), ("DAVID", "2 Samuel 5:4"), ("SOLOMON", "1 Kings 11:42"),
      ("AHAB", "1 Kings 16:30"), ("HEZEKIAH", "2 Kings 18:1"), ("JOSIAH", "2 Kings 22:1")],
     "Two kings of the united kingdom and four who ruled afterward."),
    ("fruit-of-the-spirit", "parts of the fruit of the Spirit", "Galatians", 2,
     [("LOVE", "Galatians 5:22"), ("JOY", "Galatians 5:22"), ("PEACE", "Galatians 5:22"),
      ("FAITH", "Galatians 5:22"), ("GOODNESS", "Galatians 5:22"), ("MEEKNESS", "Galatians 5:23")],
     "Paul lists the fruit of the Spirit in Galatians 5:22-23."),
    ("tabernacle", "furnishings and hangings of the tabernacle", "Exodus", 2,
     [("ARK", "Exodus 25:10"), ("TABLE", "Exodus 25:23"), ("CURTAINS", "Exodus 26:1"),
      ("VAIL", "Exodus 26:31"), ("ALTAR", "Exodus 27:1"), ("LAVER", "Exodus 30:18")],
     "The King James Version spells the veil as vail."),
    ("judges", "judges of Israel", "Judges", 3,
     [("OTHNIEL", "Judges 3:9"), ("EHUD", "Judges 3:15"), ("DEBORAH", "Judges 4:4"),
      ("BARAK", "Judges 4:6"), ("GIDEON", "Judges 6:11"), ("JEPHTHAH", "Judges 11:1"),
      ("SAMSON", "Judges 13:24")],
     "Seven of the people God raised up in the book of Judges."),
    ("plagues", "plagues sent on Egypt", "Exodus", 3,
     [("BLOOD", "Exodus 7:20"), ("FROGS", "Exodus 8:6"), ("LICE", "Exodus 8:17"),
      ("FLIES", "Exodus 8:24"), ("HAIL", "Exodus 9:23"), ("LOCUSTS", "Exodus 10:13"),
      ("DARKNESS", "Exodus 10:21")],
     "Seven of the ten plagues, in the order they fell."),
    ("acts-places", "places visited in the book of Acts", "Acts", 3,
     [("DAMASCUS", "Acts 9:3"), ("ANTIOCH", "Acts 11:26"), ("PHILIPPI", "Acts 16:12"),
      ("ATHENS", "Acts 17:15"), ("CORINTH", "Acts 18:1"), ("EPHESUS", "Acts 19:1"),
      ("ROME", "Acts 28:14")],
     "Cities from Paul's conversion to his arrival at the end of Acts."),
    ("women", "women of the Old Testament", "Genesis, Exodus and 1 Samuel", 3,
     [("SARAH", "Genesis 17:15"), ("HAGAR", "Genesis 16:1"), ("REBEKAH", "Genesis 24:15"),
      ("LEAH", "Genesis 29:16"), ("RACHEL", "Genesis 29:16"), ("MIRIAM", "Exodus 15:20"),
      ("HANNAH", "1 Samuel 1:2")],
     "Mothers, wives and a prophetess from the early books of the Old Testament."),
]


def evidence_for(verses: dict, word: str, reference: str) -> dict:
    book, numbers = reference.rsplit(" ", 1)
    text = verses[(book, *map(int, numbers.split(":")))]
    found = re.findall(rf"(?<!\w){word}(?!\w)", text, re.IGNORECASE)
    if not found:
        raise SystemExit(f"{word} is not a whole word in {reference}")
    return cite_ref(verses, reference, found[0] if len(found) == 1 else None)


def games(verses: dict) -> list[dict]:
    items = []
    for slug, things, where, difficulty, pairs, note in THEMES:
        words = [word for word, _ in pairs]
        size, directions = SETTINGS[difficulty]
        item_id = f"ws-{slug}"
        prompt = f"Find these {things} in the grid. Each one is named in {where}."
        forbid(item_id, "prompt", prompt, words)
        letters = sum(len(word) for word in words)
        if (
            not 5 <= len(words) <= 7
            or len(set(words)) != len(words)
            or any(not re.fullmatch(r"[A-Z]{3,9}", word) or len(word) > size for word in words)
            or letters > 0.45 * size * size
        ):
            raise SystemExit(f"{item_id}: words do not fit a {size}x{size} grid")
        items.append(
            item(
                item_id,
                prompt,
                note,
                [evidence_for(verses, word, reference) for word, reference in pairs],
                difficulty,
                words=words,
                size=size,
                directions=directions,
                answer="|".join(words),
            )
        )
    no_duplicates("word-search", items)
    require_spread("word-search", items, minimum_books=8)
    return [
        {
            "id": "word-search",
            "title": "Bible Word Search",
            "kind": "grid",
            "roundSize": 3,
            "deal": 3,
            "mechanic": "word-search",
            "items": items,
        }
    ]


if __name__ == "__main__":
    from pack_items import load_verses

    built = games(load_verses())
    errors = validate_games(built)
    if errors:
        raise SystemExit("\n".join(errors))
    print(f"word-search: {len(built[0]['items'])} items")
