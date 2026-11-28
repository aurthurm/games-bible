"""Build the local P2 modes from the supplied KJV markdown.

Voice, AI scripture, creator tools, and payouts are not in this pack.
Hidden Bible Names uses original sentences and says they are not scripture.
Every quotation and every evidence text comes from the supplied KJV source.
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown, unique_span  # noqa: E402
from pack_common import BOOK_IDS, finalize  # noqa: E402
from pack_items import take  # noqa: E402
import content_conversation  # noqa: E402
import content_open_answer  # noqa: E402
import content_party  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
OUTPUT = ROOT / "apps" / "mobile" / "assets" / "packs" / "local_p2_v1.json"

# Hidden Bible Names: original sentences, none of them scripture. Each hides the
# name once, across word boundaries. (id, name, sentence, evidence, span, difficulty)
HIDDEN = [
    ("hidden-jonah", "Jonah", "Some call Jon a hero, but others disagree.",
     ("Jonah", 1, 17, "prepared a great fish to swallow up Jonah"), 2),
    ("hidden-noah", "Noah", "Is that a piano, a harp, or an organ in the hall?",
     ("Hebrews", 11, 7, "Noah"), 2),
    ("hidden-ruth", "Ruth", "We flew to Peru then drove to the coast.",
     ("Ruth", 1, 16, "Ruth"), 1),
    ("hidden-amos", "Amos", "She made a mosaic from broken tiles.",
     ("Amos", 1, 1, "Amos"), 2),
    ("hidden-job", "Job", "Jo brought the cake to the party.",
     ("Job", 1, 1, "Job"), 1),
    ("hidden-eli", "Eli", "She lifted the box with ease.",
     ("1 Samuel", 1, 25, "Eli"), 2),
    ("hidden-esau", "Esau", "Yes, a user can reset the password.",
     ("Genesis", 25, 25, "Esau"), 3),
    ("hidden-eve", "Eve", "I always leave very early on Fridays.",
     ("Genesis", 3, 20, "Eve"), 1),
]


def cite(verses: dict, book: str, chapter: int, verse: int, span: str | None = None) -> dict:
    text = verses[(book, chapter, verse)]
    start = end = None
    if span is not None:
        start, end = unique_span(text, span)
    book_id = BOOK_IDS[book]
    return {
        "reference": f"{book} {chapter}:{verse}",
        "verseId": f"kjv-pce-source-v1:{book_id}.{chapter}.{verse}",
        "book": book,
        "chapter": chapter,
        "verse": verse,
        "text": text,
        "spanStart": start,
        "spanEnd": end,
    }


def _item(item_id: str, prompt: str, note: str, evidence: list[dict], difficulty: int, **extra: object) -> dict:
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


def choose(item_id: str, prompt: str, options: list[str], answer: str, note: str,
           evidence: list[dict], difficulty: int) -> dict:
    return _item(item_id, prompt, note, evidence, difficulty, options=options, answer=answer)


def typed(item_id: str, prompt: str, answer: str, note: str, evidence: list[dict],
          difficulty: int, aliases: list[str] | None = None) -> dict:
    return _item(item_id, prompt, note, evidence, difficulty, answer=answer, aliases=aliases or [])


def order(item_id: str, prompt: str, texts: list[str], note: str, evidence: list[dict],
          difficulty: int) -> dict:
    return _item(item_id, prompt, note, evidence, difficulty, options=list(texts), answer=list(texts))


# ---------------------------------------------------------------- checks


def _ref_exists(verses: dict, ref: str) -> bool:
    match = re.fullmatch(r"(.+) (\d+)(?::(\d+))?", ref)
    if not match:
        return False
    book, chapter, verse = match.group(1), int(match.group(2)), match.group(3)
    if verse is not None:
        return (book, chapter, int(verse)) in verses
    return any(key[0] == book and key[1] == chapter for key in verses)


def _only_in(verses: dict, phrase: str, book: str, chapter: int, verse: int) -> None:
    found = [key for key, text in verses.items() if phrase in text]
    if found != [(book, chapter, verse)]:
        raise SystemExit(f"{phrase!r} must be only in {book} {chapter}:{verse}, found {found}")


def _hidden_ok(verses: dict, name: str, sentence: str) -> None:
    folded = re.sub(r"[^a-z]", "", sentence.lower())
    words = re.findall(r"[a-z']+", sentence.lower())
    target = name.lower()
    if folded.count(target) != 1:
        raise SystemExit(f"{name} must be hidden exactly once in {sentence!r}")
    if target in words or any(target in word for word in words):
        raise SystemExit(f"{name} must cross word boundaries in {sentence!r}")
    if any(sentence in text for text in verses.values()):
        raise SystemExit(f"The made-up sentence appears in the supplied Bible: {sentence!r}")


def _check_game(verses: dict, game: dict) -> None:
    seen_ids: set[str] = set()
    seen_prompts: set[str] = set()
    for item in game["items"]:
        if item["id"] in seen_ids or item["prompt"] in seen_prompts:
            raise SystemExit(f"duplicate id or prompt in {game['id']}: {item['id']}")
        seen_ids.add(item["id"])
        seen_prompts.add(item["prompt"])
        options = item.get("options")
        answer = item.get("answer")
        if isinstance(answer, str) and isinstance(options, list):
            if len(set(options)) != len(options) or answer not in options:
                raise SystemExit(f"bad options in {item['id']}")
        if isinstance(answer, str) and re.search(rf"\b{re.escape(answer)}\b", item["prompt"], re.I):
            if game["kind"] in ("choose", "type") and game["id"] not in ("yes-no-unknown",):
                raise SystemExit(f"{item['id']} prompt contains its answer")


def build() -> dict:
    verses = parse_kjv_markdown(SOURCE)
    want = "I shall not want."
    _only_in(verses, want, "Psalm", 23, 1)
    shepherd = cite(verses, "Psalm", 23, 1, want)
    authored = content_party.games(verses) + content_open_answer.games(verses) + content_conversation.games(verses)

    # ----------------------------------------------------- verse-reference
    def ref_item(item_id, phrase, book, chapter, verse, answer, wrong, difficulty, note=None):
        _only_in(verses, phrase, book, chapter, verse)
        options = [answer, *wrong]
        for option in options:
            if not _ref_exists(verses, option):
                raise SystemExit(f"{option} is not in the supplied Bible")
        return choose(
            item_id,
            f"Which reference contains these words? {phrase}",
            options,
            answer,
            note or f"These words are in {book} {chapter}:{verse} and in no other verse of the supplied Bible.",
            [cite(verses, book, chapter, verse, phrase)],
            difficulty,
        )

    verse_reference = [
        choose(
            "ref-psalm-23",
            f"Which reference contains these words? {want}",
            ["Psalm 23", "Psalm 1", "Psalm 100", "Psalm 117"],
            "Psalm 23",
            "Easy reference play asks for the chapter. These words are in Psalm 23:1 and not in another book.",
            [shepherd],
            1,
        ),
        ref_item("ref-john-3-16", "God so loved the world", "John", 3, 16, "John 3:16",
                 ["1 John 4:9", "John 1:14", "Romans 5:8"], 1),
        ref_item("ref-proverbs-3-5", "Trust in the LORD with all thine heart", "Proverbs", 3, 5, "Proverbs 3:5",
                 ["Psalm 37:3", "Isaiah 26:4", "Proverbs 16:3"], 2),
        ref_item("ref-isaiah-40-31", "mount up with wings as eagles", "Isaiah", 40, 31, "Isaiah 40:31",
                 ["Psalm 103:5", "Exodus 19:4", "Deuteronomy 32:11"], 2),
        ref_item("ref-philippians-4-13", "I can do all things through Christ", "Philippians", 4, 13,
                 "Philippians 4:13", ["Philippians 4:6", "2 Corinthians 12:9", "Ephesians 3:20"], 1),
        ref_item("ref-micah-6-8", "do justly, and to love mercy", "Micah", 6, 8, "Micah 6:8",
                 ["Amos 5:24", "Hosea 6:6", "Zechariah 7:9"], 2),
        ref_item("ref-romans-8-28", "all things work together for good", "Romans", 8, 28, "Romans 8:28",
                 ["Romans 12:2", "Genesis 50:20", "Jeremiah 29:11"], 2),
        ref_item("ref-matthew-5-3", "the poor in spirit", "Matthew", 5, 3, "Matthew 5:3",
                 ["Luke 6:20", "Matthew 5:8", "Matthew 11:5"], 3),
    ]

    # ------------------------------------------------------ bible-crossword
    def cross(item_id, clue, answer, book, chapter, verse, span, note, difficulty):
        words = {1: "one", 3: "three", 4: "four", 5: "five", 6: "six", 7: "seven"}
        prompt = f"Across, {words[len(answer)]} letters: {clue}"
        if re.search(rf"\b{answer}\b", prompt, re.I):
            raise SystemExit(f"{item_id} clue contains the answer")
        return typed(item_id, prompt, answer, note, [cite(verses, book, chapter, verse, span)], difficulty)

    crossword = [
        typed(
            "cross-ruth",
            "Across, four letters: she says she will go where the other person goes.",
            "Ruth",
            "This pack has single across answers, not a large grid. Ruth 1:16 names her.",
            [cite(verses, "Ruth", 1, 16, "Ruth")],
            1,
        ),
        cross("cross-noah", "the man who prepared an ark to the saving of his house.", "Noah",
              "Hebrews", 11, 7, "Noah", "Hebrews 11:7 says Noah prepared an ark to the saving of his house.", 1),
        cross("cross-moses", "the child whose name was given because he was drawn out of the water.", "Moses",
              "Exodus", 2, 10, "Moses", "Exodus 2:10 says she called his name Moses because she drew him out of the water.", 1),
        cross("cross-david", "the one who prevailed over a Philistine with a sling and with a stone.", "David",
              "1 Samuel", 17, 50, "David prevailed", "1 Samuel 17:50 says David prevailed over the Philistine with a sling and with a stone.", 1),
        cross("cross-esther", "the woman the king made queen instead of Vashti.", "Esther",
              "Esther", 2, 17, "Esther", "Esther 2:17 says the king made Esther queen instead of Vashti.", 2),
        cross("cross-daniel", "the man the king commanded them to bring and cast into the den of lions.", "Daniel",
              "Daniel", 6, 16, "Daniel, and cast", "Daniel 6:16 says they brought Daniel and cast him into the den of lions.", 2),
        cross("cross-eve", "the name Adam gave his wife, the mother of all living.", "Eve",
              "Genesis", 3, 20, "Eve", "Genesis 3:20 says Adam called his wife's name Eve.", 1),
        cross("cross-goliath", "the champion of Gath whose height was six cubits and a span.", "Goliath",
              "1 Samuel", 17, 4, "Goliath", "1 Samuel 17:4 names the champion of Gath, Goliath, with that height.", 3),
    ]

    # ------------------------------------------------------ passage-jigsaw
    def jigsaw(item_id, label, book, chapter, first, last, difficulty, note):
        evidence = [cite(verses, book, chapter, n) for n in range(first, last + 1)]
        texts = [entry["text"] for entry in evidence]
        if len(set(texts)) != len(texts):
            raise SystemExit(f"{item_id} has repeated verse text")
        return order(item_id, f"Put these {label} verses in the order the book tells them.", texts, note, evidence, difficulty)

    passage_jigsaw = [
        jigsaw("jigsaw-genesis-1", "Genesis 1", "Genesis", 1, 1, 3, 1,
               "The order is Genesis 1:1, then 1:2, then 1:3."),
        jigsaw("jigsaw-psalm-23", "Psalm 23", "Psalm", 23, 1, 3, 1,
               "The order is Psalm 23:1, then 23:2, then 23:3."),
        jigsaw("jigsaw-john-1", "John 1", "John", 1, 1, 3, 2,
               "The order is John 1:1, then 1:2, then 1:3."),
        jigsaw("jigsaw-jonah-1", "Jonah 1", "Jonah", 1, 15, 17, 2,
               "The order is Jonah 1:15, then 1:16, then 1:17."),
        jigsaw("jigsaw-ruth-1", "Ruth 1", "Ruth", 1, 16, 18, 2,
               "The order is Ruth 1:16, then 1:17, then 1:18."),
        jigsaw("jigsaw-1-samuel-17", "1 Samuel 17", "1 Samuel", 17, 49, 51, 3,
               "The order is 1 Samuel 17:49, then 17:50, then 17:51."),
        jigsaw("jigsaw-luke-15", "Luke 15", "Luke", 15, 20, 22, 2,
               "The order is Luke 15:20, then 15:21, then 15:22."),
        jigsaw("jigsaw-matthew-2", "Matthew 2", "Matthew", 2, 9, 11, 3,
               "The order is Matthew 2:9, then 2:10, then 2:11."),
    ]

    # ---------------------------------------------------- hidden-bible-names
    hidden_names = []
    for item_id, name, sentence, (book, chapter, verse, span), difficulty in HIDDEN:
        _hidden_ok(verses, name, sentence)
        hidden_names.append(typed(
            item_id,
            "This sentence is not scripture. Spaces and punctuation do not count. "
            f"Type the Bible name that is hidden across the words: {sentence}",
            name,
            f"Ignore the spaces and the name {name} is there, across two or more words. "
            f"{book} {chapter}:{verse} is the verse that names {name}. The sentence itself is not Bible text.",
            [cite(verses, book, chapter, verse, span)],
            difficulty,
        ))

    # --------------------------------------------------------- theme-trail
    def theme(item_id, prompt, options, evidence_ref, span, note, difficulty, phrase=None):
        book, chapter, verse = evidence_ref
        if phrase:
            _only_in(verses, phrase, book, chapter, verse)
        answer = f"{book} {chapter}:{verse}"
        for option in options:
            if not _ref_exists(verses, option):
                raise SystemExit(f"{option} is not in the supplied Bible")
        return choose(item_id, prompt, [answer, *options], answer, note,
                      [cite(verses, book, chapter, verse, span)], difficulty)

    theme_trail = [
        theme("theme-wept",
              "Which passage contains the words Jesus wept? This matches the words. It does not decide a doctrine.",
              ["Psalm 23:1", "Ruth 1:16", "Romans 8:28"], ("John", 11, 35), "Jesus wept",
              "John 11:35 is the sentence Jesus wept. The other passages do not contain those words.", 1, "Jesus wept"),
        theme("theme-shepherd", "Which passage says the LORD is my shepherd and that I shall not want?",
              ["Psalm 46:1", "Proverbs 3:5", "Matthew 5:4"], ("Psalm", 23, 1), want,
              "Psalm 23:1 is the verse. The other passages are about help, trust and comfort, not a shepherd.", 1, want),
        theme("theme-charity", "Which passage names charity as the greatest of faith, hope and charity?",
              ["1 Corinthians 13:4", "Hebrews 11:1", "1 John 4:8"], ("1 Corinthians", 13, 13), "the greatest of these",
              "1 Corinthians 13:13 says faith, hope, charity abide, and the greatest of these is charity.", 2,
              "the greatest of these"),
        theme("theme-light", "Which passage says God said, Let there be light: and there was light?",
              ["Genesis 1:14", "John 8:12", "Psalm 119:105"], ("Genesis", 1, 3), "Let there be light: and there was light",
              "Genesis 1:3 has those words. Genesis 1:14 speaks of lights in the firmament, not that sentence.", 1,
              "Let there be light: and there was light"),
        theme("theme-faith", "Which passage says faith is the substance of things hoped for, the evidence of things not seen?",
              ["Romans 10:17", "James 2:17", "Ephesians 2:8"], ("Hebrews", 11, 1), "faith is the substance of things hoped for",
              "Hebrews 11:1 says what faith is. The other passages speak of faith hearing, works and grace.", 2,
              "substance of things hoped for"),
        theme("theme-rest", "Which passage invites those who labour and are heavy laden to come and receive rest?",
              ["John 14:27", "Psalm 46:10", "Philippians 4:7"], ("Matthew", 11, 28), "labour and are heavy laden",
              "Matthew 11:28 invites the heavy laden to come and promises rest. The others speak of peace and being still.", 1,
              "labour and are heavy laden"),
        theme("theme-fear-knowledge", "Which passage calls the fear of the LORD the beginning of knowledge?",
              ["Proverbs 9:10", "Psalm 111:10", "Job 28:28"], ("Proverbs", 1, 7), "beginning of knowledge",
              "Proverbs 1:7 says knowledge. Proverbs 9:10 and Psalm 111:10 say the beginning of wisdom.", 3,
              "beginning of knowledge"),
        theme("theme-courage",
              "Which passage asks Have not I commanded thee? and then says to be strong and of a good courage?",
              ["Joshua 1:8", "Deuteronomy 31:6", "Psalm 27:14"], ("Joshua", 1, 9), "Be strong and of a good courage",
              "Joshua 1:9 has the question Have not I commanded thee? before the charge to be strong.", 3,
              "Have not I commanded thee"),
    ]

    # -------------------------------------------------------- treasure-hunt
    def hunt(item_id, clue, options, evidence_ref, span, note, difficulty, phrase):
        book, chapter, verse = evidence_ref
        _only_in(verses, phrase, book, chapter, verse)
        answer = f"{book} {chapter}:{verse}"
        for option in options:
            if not _ref_exists(verses, option):
                raise SystemExit(f"{option} is not in the supplied Bible")
        return choose(item_id, f"Clue: {clue}", [answer, *options], answer, note,
                      [cite(verses, book, chapter, verse, span)], difficulty)

    treasure_hunt = [
        hunt("hunt-wept", "find the reference whose whole verse is Jesus wept.",
             ["John 11:36", "John 11:25", "John 3:16"], ("John", 11, 35), "Jesus wept",
             "The clue uses the verse words. John 11:35 is that verse.", 1, "Jesus wept"),
        hunt("hunt-sling", "find the verse where David prevails over the Philistine with a sling and with a stone.",
             ["1 Samuel 17:49", "1 Samuel 17:4", "1 Samuel 16:13"], ("1 Samuel", 17, 50),
             "David prevailed over the Philistine with a sling and with a stone",
             "1 Samuel 17:50 has those words. Verse 49 tells of the stone striking him, not the word prevailed.", 2,
             "prevailed over the Philistine"),
        hunt("hunt-live-christ", "find the verse that says to live is Christ and to die is gain.",
             ["Philippians 1:20", "Philippians 4:13", "Galatians 2:20"], ("Philippians", 1, 21), "to live [is] Christ",
             "Philippians 1:21 says to live is Christ and to die is gain.", 2, "to live [is] Christ"),
        hunt("hunt-i-am", "find the verse where God answers Moses, I AM THAT I AM.",
             ["Exodus 3:13", "Exodus 20:2", "Exodus 14:14"], ("Exodus", 3, 14), "I AM THAT I AM",
             "Exodus 3:14 has those words. Verse 13 is Moses asking for the name.", 2, "I AM THAT I AM"),
        hunt("hunt-kingdom-time", "find the verse that asks who knoweth whether thou art come to the kingdom.",
             ["Esther 4:16", "Esther 2:17", "Daniel 6:16"], ("Esther", 4, 14),
             "who knoweth whether thou art come to the kingdom",
             "Esther 4:14 asks that question.", 3, "who knoweth whether thou art come to the kingdom"),
        hunt("hunt-abram-leave", "find the verse where the LORD had said unto Abram, Get thee out of thy country.",
             ["Genesis 12:2", "Genesis 17:5", "Genesis 22:2"], ("Genesis", 12, 1), "Get thee out of thy country",
             "Genesis 12:1 says the LORD had said that to Abram.", 2, "the LORD had said unto Abram, Get thee out"),
        hunt("hunt-power", "find the verse that says ye shall receive power, after that the Holy Ghost is come upon you.",
             ["Acts 2:4", "Acts 1:9", "Luke 24:49"], ("Acts", 1, 8),
             "ye shall receive power, after that the Holy Ghost is come upon you",
             "Acts 1:8 has those words. Luke 24:49 speaks of being endued with power from on high.", 2,
             "after that the Holy Ghost is come upon you"),
        hunt("hunt-new-morning", "find the verse that says these are new every morning, and great is thy faithfulness.",
             ["Lamentations 3:22", "Psalm 30:5", "Psalm 90:14"], ("Lamentations", 3, 23), "new every morning",
             "Lamentations 3:23 says new every morning and great is thy faithfulness.", 3, "new every morning"),
    ]

    pack = {
        "packId": "local-p2",
        "revision": 2,
        "translationId": "kjv-pce-source-v1",
        "editionLabel": "King James Bible, Pure Cambridge Edition (supplied source)",
        "rightsStatus": "public-domain",
        "practiceOnly": True,
        "independentReview": False,
        "scoring": {"correct": 100, "incorrect": 0},
        "reviewedBy": "local-engineering-pack",
        "reviewedAt": "2026-11-23",
        "blocked": [],
        "games": [
            {"id": "verse-reference", "title": "Verse Reference Challenge", "kind": "choose",
             "roundSize": 5, "items": verse_reference},
            {"id": "bible-crossword", "title": "Bible Crossword", "kind": "type",
             "roundSize": 5, "items": crossword},
            {"id": "passage-jigsaw", "title": "Passage Jigsaw", "kind": "order",
             "roundSize": 3, "items": passage_jigsaw},
            {"id": "hidden-bible-names", "title": "Hidden Bible Names", "kind": "type",
             "roundSize": 5, "items": hidden_names},
            *take(authored, "bible-taboo"),
            {"id": "theme-trail", "title": "Theme Trail", "kind": "choose",
             "roundSize": 5, "items": theme_trail},
            {"id": "treasure-hunt", "title": "Bible Treasure Hunt", "kind": "choose",
             "roundSize": 5, "items": treasure_hunt},
            *take(authored, "teach-the-scholar", "reviewed-riddle", "yes-no-unknown", "draw-and-guess", "adaptive-duel", "team-relay"),
        ],
    }
    for game in pack["games"]:
        _check_game(verses, game)
    return finalize(pack)


def main() -> None:
    OUTPUT.write_text(json.dumps(build(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"wrote {OUTPUT}")


if __name__ == "__main__":
    main()
