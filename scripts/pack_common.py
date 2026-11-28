"""Shared build step for every question pack.

Build scripts call [finalize] last. It does four things, all deterministic:

1. Places each pick-one answer through a seeded, balanced shuffle, so the right
   answer is not stored first and no position dominates a game.
2. Gives every item a `difficulty` of 1, 2 or 3. An item that already carries
   one keeps it. Otherwise it is inferred from the length of the text.
3. Marks modes that were cut as `hidden` (see [HIDDEN_GAMES]).
4. Writes the cleared rights status (see [RIGHTS_STATUS]).

Nothing here writes scripture. Verse text only ever comes from kjv_md.
"""

from __future__ import annotations

import random
from typing import Any, Iterator

BOOK_IDS = {
    "Genesis": "GEN", "Exodus": "EXO", "Leviticus": "LEV", "Numbers": "NUM",
    "Deuteronomy": "DEU", "Joshua": "JOS", "Judges": "JDG", "Ruth": "RUT",
    "1 Samuel": "1SA", "2 Samuel": "2SA", "1 Kings": "1KI", "2 Kings": "2KI",
    "1 Chronicles": "1CH", "2 Chronicles": "2CH", "Ezra": "EZR", "Nehemiah": "NEH",
    "Esther": "EST", "Job": "JOB", "Psalms": "PSA", "Psalm": "PSA", "Proverbs": "PRO",
    "Ecclesiastes": "ECC", "Song of Solomon": "SNG", "Isaiah": "ISA", "Jeremiah": "JER",
    "Lamentations": "LAM", "Ezekiel": "EZK", "Daniel": "DAN", "Hosea": "HOS",
    "Joel": "JOL", "Amos": "AMO", "Obadiah": "OBA", "Jonah": "JON", "Micah": "MIC",
    "Nahum": "NAM", "Habakkuk": "HAB", "Zephaniah": "ZEP", "Haggai": "HAG",
    "Zechariah": "ZEC", "Malachi": "MAL", "Matthew": "MAT", "Mark": "MRK",
    "Luke": "LUK", "John": "JHN", "Acts": "ACT", "Romans": "ROM",
    "1 Corinthians": "1CO", "2 Corinthians": "2CO", "Galatians": "GAL",
    "Ephesians": "EPH", "Philippians": "PHP", "Colossians": "COL",
    "1 Thessalonians": "1TH", "2 Thessalonians": "2TH", "1 Timothy": "1TI",
    "2 Timothy": "2TI", "Titus": "TIT", "Philemon": "PHM", "Hebrews": "HEB",
    "James": "JAS", "1 Peter": "1PE", "2 Peter": "2PE", "1 John": "1JN",
    "2 John": "2JN", "3 John": "3JN", "Jude": "JUD", "Revelation": "REV",
}

# The Bible text is the freely downloaded public-domain KJV and the pictures are the
# project's own. Decision D16 in research/HANDOFF/DECISIONS.md.
RIGHTS_STATUS = "public-domain"

# Modes with too little genuine content to ship. The key is the game id in the
# pack, the value is (catalogue number, reason). The flag written to the pack is
# `hidden: true` plus `hiddenReason`. The decision log is
# research/HANDOFF/DECISIONS.md. A game listed here stays in the pack so its
# engine can be tested, but the home screen should not offer it. Nothing is
# hidden since decision D15's 2026-11-28 update.
HIDDEN_GAMES: dict[str, tuple[str, str]] = {}

FIXED_LABELS = (
    {"True", "False", "Not stated"},
    {"Yes", "No", "Not stated"},
    {"Yes", "No", "Unknown"},
)


def verse_ref(book: str, chapter: int, verse: int) -> str:
    return f"{book} {chapter}:{verse}"


# ---------------------------------------------------------------- choices


def _is_fixed(options: list) -> bool:
    return set(options) in FIXED_LABELS


def choice_groups(item: dict) -> Iterator[dict]:
    """Yield every pick-one in an item as a dict with `options`, `answer`, `kind`.

    `kind` is `options` for a list of strings kept under `options`, or
    `passages` for Find the Evidence, where the order of `passages` is the order
    shown and `correctPassageId` is the answer.
    """
    options = item.get("options")
    answer = item.get("answer")
    if isinstance(options, list) and isinstance(answer, str) and options and all(isinstance(o, str) for o in options):
        yield {"kind": "options", "holder": item, "options": options, "answer": answer}
    for blank in item.get("blanks", []) or []:
        opts = blank.get("options")
        if isinstance(opts, list) and opts and isinstance(blank.get("answer"), str):
            yield {"kind": "options", "holder": blank, "options": opts, "answer": blank["answer"]}
    for question in item.get("questions", []) or []:
        opts = question.get("options")
        if isinstance(opts, list) and opts and isinstance(question.get("answer"), str):
            yield {"kind": "options", "holder": question, "options": opts, "answer": question["answer"]}
    passages = item.get("passages")
    if isinstance(passages, list) and passages and item.get("correctPassageId"):
        ids = [p["passageId"] for p in passages]
        yield {"kind": "passages", "holder": item, "options": ids, "answer": item["correctPassageId"]}


def answer_index(group: dict) -> int | None:
    try:
        return group["options"].index(group["answer"])
    except ValueError:
        return None


def _apply_position(group: dict, position: int, rng: random.Random) -> None:
    options = list(group["options"])
    answer = group["answer"]
    if answer not in options:
        return
    rest = [option for option in options if option != answer]
    rng.shuffle(rest)
    position = min(position, len(options) - 1)
    ordered = [*rest[:position], answer, *rest[position:]]
    if group["kind"] == "options":
        group["holder"]["options"] = ordered
    else:
        by_id = {p["passageId"]: p for p in group["holder"]["passages"]}
        group["holder"]["passages"] = [by_id[passage_id] for passage_id in ordered]


def place_answers(game_id: str, items: list[dict]) -> None:
    """Spread answer positions evenly through a game, in a seeded order."""
    decks: dict[int, list[int]] = {}
    deck_rng = random.Random(f"deck:{game_id}")
    for item in items:
        for index, group in enumerate(choice_groups(item)):
            options = group["options"]
            if _is_fixed(options):
                continue
            count = len(options)
            if group["answer"] not in options:
                continue
            if not decks.get(count):
                deck = list(range(count))
                deck_rng.shuffle(deck)
                decks[count] = deck
            position = decks[count].pop()
            rng = random.Random(f"item:{game_id}:{item.get('id')}:{index}")
            _apply_position(group, position, rng)


# -------------------------------------------------------------- difficulty


def _first_text(item: dict) -> str:
    for key in ("text", "quotation", "claim", "prompt"):
        value = item.get(key)
        if isinstance(value, str) and value:
            return value
    evidence = item.get("evidence")
    if isinstance(evidence, dict):
        return evidence.get("text", "")
    if isinstance(evidence, list) and evidence and isinstance(evidence[0], dict):
        return evidence[0].get("text", "")
    passages = item.get("passages")
    if isinstance(passages, list) and passages:
        return passages[0].get("text", "")
    return ""


def infer_difficulty(item: dict) -> int:
    """A rough default. Authors should set `difficulty` on an item when they know."""
    if item.get("groups"):
        return 2
    if item.get("clues"):
        return 2
    length = len(_first_text(item))
    if length == 0:
        return 2
    if length < 75:
        return 1
    if length < 170:
        return 2
    return 3


def set_difficulty(items: list[dict]) -> None:
    for item in items:
        value = item.get("difficulty")
        if value is None:
            item["difficulty"] = infer_difficulty(item)
        elif value not in (1, 2, 3) or isinstance(value, bool):
            raise SystemExit(f"{item.get('id')} difficulty must be 1, 2 or 3, not {value!r}")


# ------------------------------------------------------------------ finish


def finalize(pack: dict) -> dict:
    """Place answers, set difficulty, set the hidden flag and clear rights. Returns the pack."""
    pack["rightsStatus"] = RIGHTS_STATUS
    for flag in ("licensed", "publicRelease"):
        if flag in pack:
            pack[flag] = True
    for game in pack["games"] if "games" in pack else []:
        game_id = game["id"]
        place_answers(game_id, game["items"])
        set_difficulty(game["items"])
        if game_id in HIDDEN_GAMES:
            game["hidden"] = True
            game["hiddenReason"] = HIDDEN_GAMES[game_id][1]
    if "games" not in pack:
        game_id = pack.get("gameId", pack.get("packId"))
        place_answers(game_id, pack["items"])
        set_difficulty(pack["items"])
        if game_id in HIDDEN_GAMES:
            pack["hidden"] = True
            pack["hiddenReason"] = HIDDEN_GAMES[game_id][1]
    return pack


def games_of(pack: dict) -> list[tuple[str, list[dict], dict]]:
    """Return (game id, items, flag holder) for each game in a pack."""
    if "games" in pack:
        return [(game["id"], game["items"], game) for game in pack["games"]]
    return [(pack.get("gameId", pack.get("packId")), pack["items"], pack)]
