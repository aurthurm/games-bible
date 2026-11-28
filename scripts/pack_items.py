"""Item helpers shared by the content modules that fill the formerly hidden modes.

Nothing here writes scripture. A quotation only ever comes from kjv_md.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown, unique_span  # noqa: E402
from pack_common import BOOK_IDS  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
TRANSLATION = "kjv-pce-source-v1"

_verses: dict | None = None


def load_verses() -> dict:
    global _verses
    if _verses is None:
        _verses = parse_kjv_markdown(SOURCE)
    return _verses


def cite(verses: dict, book: str, chapter: int, verse: int, span: str | None = None) -> dict:
    """An evidence node. `span` must occur once, as whole words, in the verse; None marks nothing."""
    text = verses[(book, chapter, verse)]
    start = end = None
    if span is not None:
        start, end = unique_span(text, span)
    return {
        "reference": f"{book} {chapter}:{verse}",
        "verseId": f"{TRANSLATION}:{BOOK_IDS[book]}.{chapter}.{verse}",
        "book": book,
        "chapter": chapter,
        "verse": verse,
        "text": text,
        "spanStart": start,
        "spanEnd": end,
    }


def cite_ref(verses: dict, reference: str, span: str | None = None) -> dict:
    """`cite` from a reference string such as `1 Samuel 17:40`."""
    match = re.fullmatch(r"(.+) (\d+):(\d+)", reference)
    if not match:
        raise SystemExit(f"bad reference {reference!r}")
    return cite(verses, match.group(1), int(match.group(2)), int(match.group(3)), span)


def span_text(node: dict) -> str:
    """The marked words of an evidence node, or the whole verse when nothing is marked."""
    if node["spanStart"] is None:
        return node["text"]
    return node["text"][node["spanStart"]:node["spanEnd"]]


def ref_exists(verses: dict, ref: str) -> bool:
    match = re.fullmatch(r"(.+) (\d+)(?::(\d+))?", ref)
    if not match:
        return False
    book, chapter, verse = match.group(1), int(match.group(2)), match.group(3)
    if verse is not None:
        return (book, chapter, int(verse)) in verses
    return any(key[0] == book and key[1] == chapter for key in verses)


def has_word(text: str, word: str) -> bool:
    word = word.strip()
    if not word:
        return False
    return re.search(rf"(?<!\w){re.escape(word)}(?!\w)", text, re.IGNORECASE) is not None


def forbid(item_id: str, where: str, text: str, words: list[str]) -> None:
    """Fail the build when `text` says one of `words` (an answer, an alias or a name)."""
    for word in words:
        if len(word.strip()) >= 3 and has_word(text, word):
            raise SystemExit(f"{item_id}: {where} says {word!r}: {text!r}")


def item(
    item_id: str,
    prompt: str,
    note: str,
    evidence: list[dict],
    difficulty: int,
    **extra: Any,
) -> dict:
    if difficulty not in (1, 2, 3):
        raise SystemExit(f"{item_id}: difficulty must be 1, 2 or 3")
    if not evidence:
        raise SystemExit(f"{item_id}: needs evidence")
    return {
        "id": item_id,
        "prompt": prompt,
        **extra,
        "note": note,
        "evidence": evidence,
        "difficulty": difficulty,
        "withdrawn": False,
        "withdrawnReason": None,
    }


def choose_item(
    item_id: str,
    prompt: str,
    options: list[str],
    answer: str,
    note: str,
    evidence: list[dict],
    difficulty: int,
    **extra: Any,
) -> dict:
    if answer not in options or len(set(options)) != len(options):
        raise SystemExit(f"{item_id}: the answer must be one of distinct options")
    forbid(item_id, "prompt", prompt, [answer])
    return item(item_id, prompt, note, evidence, difficulty, options=list(options), answer=answer, **extra)


def order_item(
    item_id: str,
    prompt: str,
    steps: list[str],
    note: str,
    evidence: list[dict],
    difficulty: int,
    **extra: Any,
) -> dict:
    if len(set(steps)) != len(steps):
        raise SystemExit(f"{item_id}: repeated step")
    return item(item_id, prompt, note, evidence, difficulty, options=list(steps), answer=list(steps), **extra)


def act_item(item_id: str, prompt: str, note: str, evidence: list[dict], difficulty: int, **extra: Any) -> dict:
    return item(item_id, prompt, note, evidence, difficulty, **extra)


def no_duplicates(game_id: str, items: list[dict]) -> None:
    ids = [entry["id"] for entry in items]
    prompts = [entry["prompt"] for entry in items]
    if len(set(ids)) != len(ids) or len(set(prompts)) != len(prompts):
        raise SystemExit(f"{game_id}: repeated id or prompt")


def books_of(items: list[dict]) -> set[str]:
    return {node["book"] for entry in items for node in entry["evidence"]}


def require_spread(game_id: str, items: list[dict], minimum_books: int = 4, minimum_items: int = 10) -> None:
    if len(items) < minimum_items:
        raise SystemExit(f"{game_id}: {len(items)} items, want {minimum_items}")
    if len(books_of(items)) < minimum_books:
        raise SystemExit(f"{game_id}: only {len(books_of(items))} books")
    levels = {entry["difficulty"] for entry in items}
    if levels != {1, 2, 3}:
        raise SystemExit(f"{game_id}: difficulties used {sorted(levels)}, want 1, 2 and 3")


def scene_solvable(scene: dict) -> bool:
    """Walk a scene's hotspot graph from an empty inventory. True when every `need` hotspot opens.

    A hotspot with `requires` opens only once that inventory id is held. A hotspot with `gives`
    adds that id when opened. A hotspot with neither is always open.
    """
    held: set[str] = set()
    opened: set[str] = set()
    progress = True
    while progress:
        progress = False
        for spot in scene["hotspots"]:
            if spot["id"] in opened:
                continue
            need = spot.get("requires")
            if need is not None and need not in held:
                continue
            opened.add(spot["id"])
            if spot.get("gives"):
                held.add(spot["gives"])
            progress = True
    return all(spot_id in opened for spot_id in scene["need"])


def validate_games(games: list[dict]) -> list[str]:
    """Run the shared validator over `games` as if they were a pack. Returns the error lines."""
    import copy

    from pack_common import finalize
    from pack_validator import validate_pack

    pack = finalize({"games": copy.deepcopy(games)})
    for game in pack["games"]:
        game.pop("hidden", None)
        game.pop("hiddenReason", None)
    return validate_pack(pack, load_verses(), "content").errors


def take(games: list[dict], *ids: str) -> list[dict]:
    """The games with these ids, in this order, each given a `deal` of its `roundSize` when it has none."""
    by_id = {game["id"]: game for game in games}
    missing = [game_id for game_id in ids if game_id not in by_id]
    if missing:
        raise SystemExit(f"content is missing {missing}")
    picked = []
    for game_id in ids:
        game = by_id[game_id]
        game.setdefault("deal", game["roundSize"])
        picked.append(game)
    return picked
