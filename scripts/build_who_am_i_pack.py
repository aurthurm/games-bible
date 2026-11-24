"""Build the local Who Am I? pack from the supplied KJV markdown.

Clue sentences are editorial and must not contain the identity or an alias.
The cited verse is copied exactly and is shown only after the guess is settled.
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
OUTPUT = ROOT / "apps" / "mobile" / "assets" / "packs" / "who_am_i_v1.json"

BOOK_IDS = {
    "Genesis": "GEN",
    "Exodus": "EXO",
    "Ruth": "RUT",
    "1 Samuel": "1SA",
    "2 Samuel": "2SA",
    "Jonah": "JON",
    "Matthew": "MAT",
    "Luke": "LUK",
    "John": "JHN",
    "Acts": "ACT",
}


def clue(verses: dict, book: str, chapter: int, verse: int, text: str) -> dict:
    return {
        "text": text,
        "reference": f"{book} {chapter}:{verse}",
        "book": book,
        "chapter": chapter,
        "verse": verse,
        "verseId": f"kjv-pce-source-v1:{BOOK_IDS[book]}.{chapter}.{verse}",
        "evidence": verses[(book, chapter, verse)],
    }


def leaks(text: str, name: str) -> bool:
    return re.search(rf"\b{re.escape(name)}\b", text, re.IGNORECASE) is not None


def item(
    verses: dict,
    *,
    item_id: str,
    identity: str,
    aliases: list[str],
    rejected: list[str],
    disambiguation: str,
    clues: list[dict],
    withdrawn: bool = False,
    withdrawn_reason: str | None = None,
    teaching: str | None = None,
) -> dict:
    blocked = [identity, *aliases]
    for entry in clues:
        for name in blocked:
            if leaks(entry["text"], name):
                raise SystemExit(f"{item_id} clue leaks {name!r}: {entry['text']}")
    if len(clues) != 5:
        raise SystemExit(f"{item_id} needs 5 clues")
    line = (teaching or "").strip()
    if withdrawn:
        line = ""
    elif not line:
        raise SystemExit(f"{item_id} needs a teaching line")
    built = {
        "id": item_id,
        "identity": identity,
        "aliases": aliases,
        "rejected": rejected,
        "disambiguation": disambiguation,
        "clues": clues,
    }
    if line:
        built["teaching"] = line
    built["withdrawn"] = withdrawn
    built["withdrawnReason"] = withdrawn_reason
    return built


def build() -> dict:
    verses = parse_kjv_markdown(SOURCE)
    items = [
        item(
            verses,
            item_id="who-joseph-son-of-jacob",
            identity="Joseph son of Jacob",
            aliases=["Joseph"],
            rejected=["Joseph of Arimathea", "Joseph the husband of Mary"],
            disambiguation="Joseph son of Jacob, later set over Egypt. Not Joseph of Arimathea, and not Joseph the husband of Mary.",
            clues=[
                clue(verses, "Genesis", 37, 3, "His father loved him more than the other children because he was the son of his old age, and gave him a coat of many colours."),
                clue(verses, "Genesis", 37, 28, "Merchants lifted him out of a pit and sold him for twenty pieces of silver, and he was taken to Egypt."),
                clue(verses, "Genesis", 40, 8, "He told dreamers that interpretations belong to God, and he asked them to tell him their dreams."),
                clue(verses, "Genesis", 41, 41, "Pharaoh set him over all the land of Egypt."),
                clue(verses, "Genesis", 45, 4, "He told his brothers that he was the one they had sold into Egypt."),
            ],
            teaching="These verses follow Joseph from the coat of many colours his father gave him to Pharaoh setting him over Egypt, and to Joseph telling his brothers they sold him there.",
        ),
        item(
            verses,
            item_id="who-moses",
            identity="Moses",
            aliases=[],
            rejected=["Pharaoh"],
            disambiguation="Moses, drawn out of the water and sent to Pharaoh.",
            clues=[
                clue(verses, "Exodus", 2, 3, "As a child he was laid in an ark of bulrushes among the flags by a river."),
                clue(verses, "Exodus", 2, 10, "Pharaoh's daughter raised him as her son because she had drawn him out of the water."),
                clue(verses, "Exodus", 3, 4, "God called to him twice from the midst of a bush, and he answered."),
                clue(verses, "Exodus", 3, 10, "God sent him to Pharaoh to bring the children of Israel out of Egypt."),
                clue(verses, "Exodus", 14, 21, "He stretched out his hand over the sea, and the waters were divided."),
            ],
            teaching="These verses name Moses as the child drawn out of the water and the one God sent to Pharaoh, who stretched out his hand over the sea.",
        ),
        item(
            verses,
            item_id="who-david",
            identity="David",
            aliases=[],
            rejected=["Jesse", "Samuel"],
            disambiguation="David, Jesse's youngest son, later anointed king over Israel.",
            clues=[
                clue(verses, "1 Samuel", 16, 11, "He was Jesse's youngest son, and he was keeping the sheep."),
                clue(verses, "1 Samuel", 16, 13, "Samuel anointed him with oil from a horn while his brothers watched."),
                clue(verses, "1 Samuel", 17, 49, "A stone from his sling struck a Philistine in the forehead."),
                clue(verses, "1 Samuel", 17, 50, "He defeated that Philistine with a sling and a stone, and there was no sword in his hand."),
                clue(verses, "2 Samuel", 5, 3, "At Hebron the elders anointed him king over Israel."),
            ],
            teaching="These verses follow David, Jesse's youngest son, from keeping the sheep to the stone that struck the Philistine and the day he was anointed king over Israel.",
        ),
        item(
            verses,
            item_id="who-ruth",
            identity="Ruth",
            aliases=["Ruth the Moabitess"],
            rejected=["Naomi", "Orpah", "Boaz"],
            disambiguation="Ruth the Moabitess, who stayed with Naomi and married Boaz.",
            clues=[
                clue(verses, "Ruth", 2, 2, "She asked Naomi if she could glean ears of corn in the field."),
                clue(verses, "Ruth", 1, 22, "She was a woman of Moab, and she returned with her mother-in-law to Bethlehem at barley harvest."),
                clue(verses, "Ruth", 3, 9, "She asked a near kinsman to spread his skirt over her."),
                clue(verses, "Ruth", 1, 16, "She told Naomi that Naomi's people would be her people, and Naomi's God her God."),
                clue(verses, "Ruth", 4, 13, "Boaz took her as his wife, and she bore a son."),
            ],
            teaching="These verses follow Ruth the Moabitess as she stays with Naomi, asks a near kinsman to spread his skirt over her, and bears Boaz a son.",
        ),
        item(
            verses,
            item_id="who-mary-mother-of-jesus",
            identity="Mary the mother of Jesus",
            aliases=["Mary mother of Jesus"],
            rejected=["Mary", "Mary Magdalene"],
            disambiguation="Mary the mother of Jesus. The name Mary alone is not enough, and Mary Magdalene is a different person.",
            clues=[
                clue(verses, "Luke", 1, 31, "She was told she would conceive and bring forth a son, and call him Jesus."),
                clue(verses, "Luke", 2, 7, "She wrapped her firstborn son in swaddling clothes and laid him in a manger, because there was no room in the inn."),
                clue(verses, "Luke", 1, 30, "An angel told her not to be afraid, because she had found favour with God."),
                clue(verses, "Luke", 1, 27, "She was a virgin espoused to a man of the house of David."),
                clue(verses, "Matthew", 1, 16, "A genealogy says Jesus, who is called Christ, was born of her."),
            ],
            teaching="These verses say Mary, a virgin espoused to Joseph, was told she would bring forth a son named Jesus, and that her firstborn was laid in a manger.",
        ),
        item(
            verses,
            item_id="who-paul",
            identity="Paul",
            aliases=["Saul", "Saul of Tarsus"],
            rejected=["Gamaliel", "Ananias"],
            disambiguation="Paul, also called Saul, from Tarsus. Gamaliel was his teacher, not this person.",
            clues=[
                clue(verses, "Acts", 9, 3, "As he neared Damascus, a light from heaven suddenly shone around him."),
                clue(verses, "Acts", 9, 4, "He fell to the earth and heard a voice ask why he was persecuting the speaker."),
                clue(verses, "Acts", 9, 15, "The Lord called him a chosen vessel to bear his name before the Gentiles and kings."),
                clue(verses, "Acts", 22, 3, "He said he was a Jew, born in Tarsus, and brought up at the feet of Gamaliel."),
                clue(verses, "Acts", 13, 9, "One sentence in the account gives him two names."),
            ],
            teaching="These verses follow Saul, also called Paul, from the light near Damascus and the voice that asked why he was persecuting the speaker, to the sentence that gives him both names.",
        ),
        item(
            verses,
            item_id="who-jonah-withdrawn",
            identity="Jonah",
            aliases=[],
            rejected=["Nineveh"],
            disambiguation="Jonah. This item is withdrawn and is not dealt.",
            withdrawn=True,
            withdrawn_reason="Withdrawn before publication so an unpublished identity is never dealt in this practice set.",
            clues=[
                clue(verses, "Jonah", 1, 3, "He paid the fare at Joppa and boarded a ship to flee to Tarshish from the presence of the LORD."),
                clue(verses, "Jonah", 1, 17, "A great fish swallowed him, and he was in its belly three days and three nights."),
                clue(verses, "Jonah", 2, 1, "He prayed to the LORD from the fish's belly."),
                clue(verses, "Jonah", 3, 4, "He cried that in forty days Nineveh would be overthrown."),
                clue(verses, "Jonah", 4, 1, "When the city was spared, it displeased him and he was very angry."),
            ],
        ),
    ]
    from john_gospel import who_am_i_items  # noqa: E402

    items.extend(who_am_i_items(verses))
    return {
        "packId": "who-am-i-starter",
        "revision": 1,
        "gameId": "g03-who-am-i",
        "engine": "clues",
        "ruleVersion": 1,
        "translationId": "kjv-pce-source-v1",
        "editionLabel": "King James Bible, Pure Cambridge Edition (supplied source)",
        "rightsStatus": "unresolved-not-for-public-distribution",
        "language": "en",
        "offline": True,
        "practiceOnly": True,
        "independentReview": False,
        "portraits": False,
        "reviewedBy": "local-engineering-pack",
        "reviewedAt": "2026-11-22",
        "scoring": {"byCluesRevealed": [100, 80, 60, 40, 20], "incorrect": 0, "maxGuesses": 3},
        "items": items,
    }


def main() -> None:
    pack = build()
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text(json.dumps(pack, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"wrote {OUTPUT} ({len(pack['items'])} items)")


if __name__ == "__main__":
    main()
