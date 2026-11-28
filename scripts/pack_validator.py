"""Validate every question pack against shared content rules.

Run `python3 scripts/pack_validator.py` to check apps/mobile/assets/packs.
The same checks run under pytest in tests/test_pack_validator.py.

Errors fail the build. Warnings are for an editor to read.

Errors
  difficulty        every item has an integer difficulty of 1, 2 or 3
  filler            no item id is a `plus-` filler id
  withdrawn         a withdrawn item gives a reason
  hidden            a hidden game gives a reason
  min-items         a game that is not hidden has at least MIN_ACTIVE active items
  options           options are distinct within an item and hold the answer
  balance           with six or more pick-one items in a game, no answer position
                    holds more than half of them (or more than an even share, when
                    the choices are fewer than three)
  leak              the answer is not a whole word of the prompt/quotation/claim
                    and a Who Am I clue does not say the person's name
  duplicates        no repeated id, prompt, quotation, claim, verse, board or group
  evidence          every cited verse equals the supplied KJV text
Warnings
  spread            with six or more active items, one book supplies more than half
"""

from __future__ import annotations

import json
import math
import re
import sys
from collections import Counter
from pathlib import Path
from typing import Any, Iterator

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown  # noqa: E402
from pack_common import FIXED_LABELS, choice_groups, games_of  # noqa: E402

PACKS = ROOT / "apps" / "mobile" / "assets" / "packs"
SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"

MIN_ACTIVE = 6
BALANCE_FROM = 6
SPREAD_FROM = 6
SPREAD_SHARE = 0.5
TEXT_FIELDS = ("prompt", "quotation", "claim")


class Report:
    def __init__(self) -> None:
        self.errors: list[str] = []
        self.warnings: list[str] = []

    def error(self, rule: str, where: str, message: str) -> None:
        self.errors.append(f"[{rule}] {where}: {message}")

    def warn(self, rule: str, where: str, message: str) -> None:
        self.warnings.append(f"[{rule}] {where}: {message}")

    def extend(self, other: "Report") -> None:
        self.errors.extend(other.errors)
        self.warnings.extend(other.warnings)


def _active(items: list[dict]) -> list[dict]:
    return [item for item in items if not item.get("withdrawn")]


def _norm(text: str) -> str:
    return re.sub(r"\s+", " ", re.sub(r"[^\w\s]", "", text.casefold())).strip()


def _has_word(text: str, word: str) -> bool:
    word = word.strip()
    if len(word) < 3:
        return False
    return re.search(rf"(?<!\w){re.escape(word)}(?!\w)", text, re.IGNORECASE) is not None


def _walk(value: Any) -> Iterator[dict]:
    if isinstance(value, dict):
        yield value
        for child in value.values():
            yield from _walk(child)
    elif isinstance(value, list):
        for child in value:
            yield from _walk(child)


def _books(unit: Any) -> set[str]:
    return {node["book"] for node in _walk(unit) if isinstance(node.get("book"), str)}


def _units(item: dict) -> list[dict]:
    if item.get("groups"):
        return list(item["groups"])
    return [item]


def check_item_fields(game_id: str, items: list[dict], report: Report) -> None:
    ids: Counter = Counter(str(item.get("id")) for item in items)
    for item_id, count in ids.items():
        if count > 1:
            report.error("duplicates", game_id, f"id {item_id} is used {count} times")
    for item in items:
        where = f"{game_id}/{item.get('id')}"
        difficulty = item.get("difficulty")
        if isinstance(difficulty, bool) or difficulty not in (1, 2, 3):
            report.error("difficulty", where, f"difficulty must be 1, 2 or 3, got {difficulty!r}")
        if str(item.get("id", "")).startswith("plus-") or "plus-" in str(item.get("id", "")):
            report.error("filler", where, "filler id")
        if item.get("withdrawn") and not item.get("withdrawnReason"):
            report.error("withdrawn", where, "withdrawn without a reason")


def check_options(game_id: str, items: list[dict], report: Report) -> None:
    for item in _active(items):
        where = f"{game_id}/{item.get('id')}"
        for group in choice_groups(item):
            options = group["options"]
            if len({_norm(str(o)) for o in options}) != len(options):
                report.error("options", where, f"duplicate options {options}")
            if group["answer"] not in options:
                report.error("options", where, f"answer {group['answer']!r} is not in the options")
        options = item.get("options")
        if isinstance(item.get("answer"), list) and isinstance(options, list):
            if len({_norm(str(o)) for o in options}) != len(options):
                report.error("options", where, "duplicate options in an order item")
            if sorted(map(str, options)) != sorted(map(str, item["answer"])):
                report.error("options", where, "order answer does not match the options")


def check_balance(game_id: str, items: list[dict], report: Report) -> None:
    positions: Counter = Counter()
    sizes: list[int] = []
    for item in _active(items):
        for group in choice_groups(item):
            options = group["options"]
            if set(options) in FIXED_LABELS or group["answer"] not in options:
                continue
            positions[options.index(group["answer"])] += 1
            sizes.append(len(options))
    total = sum(positions.values())
    if total < BALANCE_FROM:
        return
    allowed = max(0.5, math.ceil(total / min(sizes)) / total)
    for position, count in sorted(positions.items()):
        if count / total > allowed + 1e-9:
            report.error(
                "balance",
                game_id,
                f"answer sits at position {position + 1} in {count}/{total} items ({count / total:.0%}); max {allowed:.0%}",
            )


def check_leaks(game_id: str, items: list[dict], report: Report) -> None:
    for item in _active(items):
        where = f"{game_id}/{item.get('id')}"
        answer = item.get("answer")
        if item.get("grid"):
            answer = None  # a word search names its target on purpose
        if isinstance(answer, str) and answer not in {label for labels in FIXED_LABELS for label in labels}:
            for field in TEXT_FIELDS:
                value = item.get(field)
                if isinstance(value, str) and _has_word(value, answer):
                    report.error("leak", where, f"answer {answer!r} appears in {field}")
        if item.get("clues") and item.get("identity"):
            names = [item["identity"], *item.get("aliases", [])]
            first = item["identity"].split()[0]
            if first[:1].isupper() and first not in {"The", "A", "An"}:
                names.append(first)
            for index, clue in enumerate(item["clues"], 1):
                for name in names:
                    if _has_word(clue.get("text", ""), name):
                        report.error("leak", where, f"clue {index} says {name!r}")


def _fingerprint(item: dict) -> str | None:
    for field in TEXT_FIELDS:
        value = item.get(field)
        if isinstance(value, str) and value:
            answer = item.get("answer")
            return f"{field}:{_norm(value)}|{_norm(answer) if isinstance(answer, str) else ''}"
    if item.get("verseId") and item.get("blanks") is not None:
        answers = tuple((blank["start"], blank["end"]) for blank in item["blanks"])
        return f"blanks:{item['verseId']}|{item.get('kind')}|{answers}"
    if item.get("verseId"):
        return f"verse:{item['verseId']}"
    if item.get("identity"):
        return f"who:{_norm(item['identity'])}"
    if item.get("reference") and item.get("verses"):
        return f"chapter:{item['reference']}"
    return None


def check_duplicates(game_id: str, items: list[dict], report: Report) -> None:
    seen: dict[str, str] = {}
    for item in _active(items):
        fingerprint = _fingerprint(item)
        if fingerprint is None:
            continue
        if fingerprint in seen:
            report.error("duplicates", game_id, f"{item.get('id')} repeats {seen[fingerprint]}")
        else:
            seen[fingerprint] = str(item.get("id"))
    boards: dict[frozenset, str] = {}
    groups: dict[frozenset, str] = {}
    for item in _active(items):
        if not item.get("groups"):
            continue
        words = frozenset(w for g in item["groups"] for w in g["words"])
        if words in boards:
            report.error("duplicates", game_id, f"board {item['id']} has the same words as {boards[words]}")
        boards[words] = item["id"]
        for group in item["groups"]:
            key = frozenset(group["words"])
            label = _norm(group.get("label", ""))
            if key in groups:
                report.error("duplicates", game_id, f"group {group['id']} in {item['id']} repeats {groups[key]}")
            groups[key] = f"{item['id']}/{group['id']}"
            if any(_has_word(group.get("label", ""), word) for word in group["words"]):
                report.error("leak", f"{game_id}/{item['id']}", f"label {group['label']!r} contains one of its words")
            if not label:
                report.error("leak", f"{game_id}/{item['id']}", f"group {group['id']} has no label")
        labels = [_norm(g.get("label", "")) for g in item["groups"]]
        if len(set(labels)) != len(labels):
            report.error("duplicates", game_id, f"board {item['id']} repeats a category label")


def check_spread(game_id: str, items: list[dict], report: Report) -> None:
    units = [unit for item in _active(items) for unit in _units(item)]
    if len(units) < SPREAD_FROM:
        return
    counts: Counter = Counter()
    for unit in units:
        for book in _books(unit):
            counts[book] += 1
    if not counts:
        return
    book, count = counts.most_common(1)[0]
    if count / len(units) > SPREAD_SHARE:
        report.warn("spread", game_id, f"{book} supplies {count}/{len(units)} items ({count / len(units):.0%})")


def check_evidence(game_id: str, items: list[dict], verses: dict, report: Report) -> None:
    for item in items:
        for node in _walk(item):
            if not all(isinstance(node.get(key), (str, int)) for key in ("book", "chapter", "verse")):
                continue
            if isinstance(node.get("chapter"), bool):
                continue
            key = (node["book"], node["chapter"], node["verse"])
            text = node.get("evidence") if isinstance(node.get("evidence"), str) else node.get("text")
            if not isinstance(text, str):
                continue
            if key not in verses:
                report.error("evidence", f"{game_id}/{item.get('id')}", f"{key} is not in the KJV source")
            elif verses[key] != text:
                report.error("evidence", f"{game_id}/{item.get('id')}", f"{key} text differs from the KJV source")


def check_game(game_id: str, items: list[dict], holder: dict, verses: dict | None, report: Report) -> None:
    check_item_fields(game_id, items, report)
    hidden = bool(holder.get("hidden"))
    if hidden and not holder.get("hiddenReason"):
        report.error("hidden", game_id, "hidden without hiddenReason")
    active = _active(items)
    if not hidden and len(active) < MIN_ACTIVE:
        report.error("min-items", game_id, f"{len(active)} active items; need {MIN_ACTIVE} or hide the game")
    check_options(game_id, items, report)
    check_balance(game_id, items, report)
    check_leaks(game_id, items, report)
    check_duplicates(game_id, items, report)
    check_spread(game_id, items, report)
    if verses is not None:
        check_evidence(game_id, items, verses, report)


def validate_pack(pack: dict, verses: dict | None = None, label: str = "pack") -> Report:
    report = Report()
    for game_id, items, holder in games_of(pack):
        check_game(f"{label}:{game_id}", items, holder, verses, report)
    return report


def validate_all(packs_dir: Path = PACKS, source: Path = SOURCE) -> Report:
    verses = parse_kjv_markdown(source)
    report = Report()
    for path in sorted(packs_dir.glob("*.json")):
        pack = json.loads(path.read_text(encoding="utf-8"))
        report.extend(validate_pack(pack, verses, path.stem))
    return report


def main() -> int:
    report = validate_all()
    for line in report.warnings:
        print("WARN ", line)
    for line in report.errors:
        print("ERROR", line)
    print(f"{len(report.errors)} errors, {len(report.warnings)} warnings")
    return 1 if report.errors else 0


if __name__ == "__main__":
    raise SystemExit(main())
