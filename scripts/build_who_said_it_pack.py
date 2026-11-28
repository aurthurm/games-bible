"""Build Who Said It? from the supplied KJV markdown.

The quotation is shown before the answer. It must not contain the speaker's
name. The evidence verse must name the speaker. No portrait is used. A
withdrawn item is not dealt.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown, unique_span  # noqa: E402
from pack_common import BOOK_IDS, finalize  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
OUTPUT = ROOT / "apps" / "mobile" / "assets" / "packs" / "who_said_it_v1.json"


def item(
    verses: dict,
    *,
    item_id: str,
    quotation: str,
    speech: str,
    note: str,
    options: list[str],
    answer: str,
    speaker_note: str,
    book: str,
    chapter: int,
    verse: int,
    withdrawn: bool = False,
    withdrawn_reason: str | None = None,
    difficulty: int | None = None,
) -> dict:
    if speech not in {"narration", "direct"}:
        raise SystemExit(f"{item_id} speech must be narration or direct")
    if answer not in options or len(options) != 4 or len(set(options)) != 4:
        raise SystemExit(f"{item_id} needs four options, including the answer")
    if answer in quotation or answer in note:
        raise SystemExit(f"{item_id} shows the speaker before the answer")
    text = verses[(book, chapter, verse)]
    start, end = unique_span(text, quotation)
    if not withdrawn:
        if answer not in text:
            raise SystemExit(f"{item_id} evidence does not name {answer}")
        if not speaker_note:
            raise SystemExit(f"{item_id} needs a speaker note")
    book_id = BOOK_IDS[book]
    built = {
        "id": item_id,
        "quotation": quotation,
        "speech": speech,
        "note": note,
        "options": options,
        "answer": answer,
        "speakerNote": speaker_note,
        "withdrawn": withdrawn,
        "withdrawnReason": withdrawn_reason,
        "evidence": {
            "reference": f"{book} {chapter}:{verse}",
            "verseId": f"kjv-pce-source-v1:{book_id}.{chapter}.{verse}",
            "book": book,
            "chapter": chapter,
            "verse": verse,
            "text": text,
            "spanStart": start,
            "spanEnd": end,
        },
    }
    if difficulty is not None:
        built["difficulty"] = difficulty
    return built


ITEMS = [
    dict(
        item_id="said-let-my-people-go",
        quotation="Let my people go, that they may hold a feast unto me in the wilderness.",
        speech="narration",
        note="Narration says these words were told to Pharaoh.",
        options=["Pharaoh", "Moses and Aaron", "Joshua", "Joseph"],
        answer="Moses and Aaron",
        speaker_note="The verse names Moses and Aaron as the ones who told Pharaoh. They are reporting what the LORD saith.",
        book="Exodus", chapter=5, verse=1, difficulty=1,
    ),
    dict(
        item_id="said-thou-art-the-christ",
        quotation="Thou art the Christ, the Son of the living God.",
        speech="direct",
        note="The verse says the speaker answered with these words.",
        options=["Jesus", "John", "Judas", "Simon Peter"],
        answer="Simon Peter",
        speaker_note="Simon Peter speaks. The verse says he answered and said this.",
        book="Matthew", chapter=16, verse=16, difficulty=1,
    ),
    dict(
        item_id="said-lamb-of-god",
        quotation="Behold the Lamb of God, which taketh away the sin of the world.",
        speech="direct",
        note="The verse says the speaker saith these words while seeing Jesus.",
        options=["Jesus", "Peter", "Andrew", "John"],
        answer="John",
        speaker_note="John speaks. Jesus is the one he sees, not the speaker.",
        book="John", chapter=1, verse=29, difficulty=2,
    ),
    dict(
        item_id="said-magnify-the-lord",
        quotation="My soul doth magnify the Lord",
        speech="direct",
        note="The verse says the speaker said these words.",
        options=["Elisabeth", "Mary", "Zacharias", "Anna"],
        answer="Mary",
        speaker_note="Mary speaks. The verse says Mary said this.",
        book="Luke", chapter=1, verse=46, difficulty=1,
    ),
    dict(
        item_id="said-she-believes",
        quotation="I believe that thou art the Christ, the Son of God, which should come into the world.",
        speech="direct",
        note="The verse says she saith these words.",
        options=["Mary", "Martha", "Peter", "John"],
        answer="Martha",
        speaker_note="This verse only says she. It does not name the speaker.",
        book="John", chapter=11, verse=27,
        withdrawn=True,
        withdrawn_reason="The verse says she and does not name the speaker.",
        difficulty=2,
    ),
    dict(
        item_id="said-brothers-keeper",
        quotation="I know not: [Am] I my brother’s keeper?",
        speech="direct",
        note="The LORD has just asked this speaker where a brother is.",
        options=["Cain", "Abel", "Esau", "Lamech"],
        answer="Cain",
        speaker_note="Cain speaks. The verse says the LORD asked him where Abel was, and he answered.",
        book="Genesis", chapter=4, verse=9, difficulty=1,
    ),
    dict(
        item_id="said-god-will-provide-a-lamb",
        quotation="God will provide himself a lamb for a burnt offering",
        speech="direct",
        note="A father answers his son's question about what will be offered.",
        options=["Abraham", "Isaac", "Jacob", "Noah"],
        answer="Abraham",
        speaker_note="Abraham speaks. The verse says Abraham said this to his son.",
        book="Genesis", chapter=22, verse=8, difficulty=2,
    ),
    dict(
        item_id="said-sarah-laughed-within",
        quotation="After I am waxed old shall I have pleasure, my lord being old also?",
        speech="narration",
        note="Narration reports what this woman said to herself when she laughed.",
        options=["Rebekah", "Sarah", "Rachel", "Leah"],
        answer="Sarah",
        speaker_note="Sarah speaks, but only within herself. The verse says she laughed within herself, saying this.",
        book="Genesis", chapter=18, verse=12, difficulty=2,
    ),
    dict(
        item_id="said-come-near-to-me",
        quotation="Come near to me, I pray you.",
        speech="direct",
        note="A man in Egypt calls his brethren closer.",
        options=["Judah", "Reuben", "Benjamin", "Joseph"],
        answer="Joseph",
        speaker_note="Joseph speaks. The verse says he said this to his brethren before telling them who he was.",
        book="Genesis", chapter=45, verse=4, difficulty=2,
    ),
    dict(
        item_id="said-speak-thy-servant-heareth",
        quotation="Speak; for thy servant heareth.",
        speech="direct",
        note="The verse says the speaker answered after the LORD called him by name twice.",
        options=["Eli", "Samuel", "Saul", "David"],
        answer="Samuel",
        speaker_note="Samuel speaks. The verse says Samuel answered when the LORD called Samuel, Samuel.",
        book="1 Samuel", chapter=3, verse=10, difficulty=1,
    ),
    dict(
        item_id="said-woman-of-sorrowful-spirit",
        quotation="I [am] a woman of a sorrowful spirit",
        speech="direct",
        note="A woman answers a priest who thought she was drunken.",
        options=["Peninnah", "Hannah", "Naomi", "Michal"],
        answer="Hannah",
        speaker_note="Hannah speaks. The verse says Hannah answered and said this.",
        book="1 Samuel", chapter=1, verse=15, difficulty=2,
    ),
    dict(
        item_id="said-sword-spear-and-shield",
        quotation="Thou comest to me with a sword, and with a spear, and with a shield",
        speech="direct",
        note="A young man answers a Philistine who came out to fight.",
        options=["Saul", "Jonathan", "Goliath", "David"],
        answer="David",
        speaker_note="David speaks. The verse says David said this to the Philistine.",
        book="1 Samuel", chapter=17, verse=45, difficulty=1,
    ),
    dict(
        item_id="said-thou-art-the-man",
        quotation="Thou [art] the man.",
        speech="direct",
        note="A prophet speaks to a king and then says what the LORD saith.",
        options=["Gad", "Nathan", "Samuel", "Elijah"],
        answer="Nathan",
        speaker_note="Nathan speaks. The verse says Nathan said this to David.",
        book="2 Samuel", chapter=12, verse=7, difficulty=2,
    ),
    dict(
        item_id="said-halt-between-two-opinions",
        quotation="How long halt ye between two opinions?",
        speech="direct",
        note="A prophet speaks to all the people, and they answer him not a word.",
        options=["Elisha", "Ahab", "Isaiah", "Elijah"],
        answer="Elijah",
        speaker_note="Elijah speaks. The verse says Elijah came to all the people and said this.",
        book="1 Kings", chapter=18, verse=21, difficulty=2,
    ),
    dict(
        item_id="said-i-will-not-rule-over-you",
        quotation="I will not rule over you, neither shall my son rule over you: the LORD shall rule over you.",
        speech="direct",
        note="A judge refuses to be made ruler over the people.",
        options=["Barak", "Samson", "Gideon", "Samuel"],
        answer="Gideon",
        speaker_note="Gideon speaks. The verse says Gideon said this to them.",
        book="Judges", chapter=8, verse=23, difficulty=3,
    ),
    dict(
        item_id="said-let-me-die-with-the-philistines",
        quotation="Let me die with the Philistines.",
        speech="direct",
        note="A man bows himself with all his might, and the house falls.",
        options=["Gideon", "Samson", "Saul", "Jonathan"],
        answer="Samson",
        speaker_note="Samson speaks. The verse says Samson said this before the house fell.",
        book="Judges", chapter=16, verse=30, difficulty=2,
    ),
    dict(
        item_id="said-intreat-me-not-to-leave-thee",
        quotation="Intreat me not to leave thee",
        speech="direct",
        note="A woman from Moab answers her mother-in-law.",
        options=["Naomi", "Orpah", "Ruth", "Rahab"],
        answer="Ruth",
        speaker_note="Ruth speaks. The verse says Ruth said this to Naomi.",
        book="Ruth", chapter=1, verse=16, difficulty=1,
    ),
    dict(
        item_id="said-the-adversary-and-enemy",
        quotation="The adversary and enemy [is] this wicked Haman.",
        speech="direct",
        note="A queen names the enemy of her people before the king.",
        options=["Mordecai", "Vashti", "Haman", "Esther"],
        answer="Esther",
        speaker_note="Esther speaks. The verse says Esther said this, and that Haman was then afraid.",
        book="Esther", chapter=7, verse=6, difficulty=2,
    ),
    dict(
        item_id="said-let-thy-gifts-be-to-thyself",
        quotation="Let thy gifts be to thyself, and give thy rewards to another",
        speech="direct",
        note="The verse says the speaker answered before the king and refused his rewards.",
        options=["Shadrach", "Daniel", "Nebuchadnezzar", "Belshazzar"],
        answer="Daniel",
        speaker_note="Daniel speaks. The verse says Daniel answered and said this before the king.",
        book="Daniel", chapter=5, verse=17, difficulty=3,
    ),
    dict(
        item_id="said-any-good-thing-out-of-nazareth",
        quotation="Can there any good thing come out of Nazareth?",
        speech="direct",
        note="A man answers a friend who has just told him about Jesus.",
        options=["Philip", "Andrew", "Nathanael", "Thomas"],
        answer="Nathanael",
        speaker_note="Nathanael speaks. The verse says Nathanael said this, and Philip answered, Come and see.",
        book="John", chapter=1, verse=46, difficulty=2,
    ),
    dict(
        item_id="said-my-lord-and-my-god",
        quotation="My Lord and my God.",
        speech="direct",
        note="The verse says a disciple answered the risen Jesus.",
        options=["Peter", "Philip", "Thomas", "Judas"],
        answer="Thomas",
        speaker_note="Thomas speaks. The verse says Thomas answered and said this.",
        book="John", chapter=20, verse=28, difficulty=1,
    ),
    dict(
        item_id="said-what-is-truth",
        quotation="What is truth?",
        speech="direct",
        note="The verse says a governor spoke to Jesus, then went out again to the Jews.",
        options=["Herod", "Caiaphas", "Pilate", "Felix"],
        answer="Pilate",
        speaker_note="Pilate speaks. The verse says Pilate saith this to Jesus before going out to the Jews.",
        book="John", chapter=18, verse=38, difficulty=2,
    ),
    dict(
        item_id="said-half-of-my-goods",
        quotation="the half of my goods I give to the poor",
        speech="direct",
        note="A man stood and spoke to the Lord about what he would give away.",
        options=["Matthew", "Nicodemus", "Zacchaeus", "Bartimaeus"],
        answer="Zacchaeus",
        speaker_note="Zacchaeus speaks. The verse says Zacchaeus stood and said this unto the Lord.",
        book="Luke", chapter=19, verse=8, difficulty=2,
    ),
    dict(
        item_id="said-almost-thou-persuadest-me",
        quotation="Almost thou persuadest me to be a Christian.",
        speech="direct",
        note="A king answers a prisoner who has been speaking in his defence.",
        options=["Festus", "Felix", "Agrippa", "Paul"],
        answer="Agrippa",
        speaker_note="Agrippa speaks. The verse says Agrippa said this to Paul.",
        book="Acts", chapter=26, verse=28, difficulty=3,
    ),
    dict(
        item_id="said-understandest-thou-what-thou-readest",
        quotation="Understandest thou what thou readest?",
        speech="narration",
        note="Narration says a man ran up to a traveller who was reading the prophet aloud.",
        options=["Ananias", "Barnabas", "Philip", "Paul"],
        answer="Philip",
        speaker_note="Philip speaks. The verse says Philip ran up, heard him read, and asked this.",
        book="Acts", chapter=8, verse=30, difficulty=3,
    ),
]


def build() -> dict:
    verses = parse_kjv_markdown(SOURCE)
    pack = {
        "packId": "who-said-it-starter",
        "revision": 1,
        "gameId": "g02-who-said-it",
        "engine": "answer",
        "ruleVersion": 1,
        "translationId": "kjv-pce-source-v1",
        "editionLabel": "King James Bible, Pure Cambridge Edition (supplied source)",
        "rightsStatus": "public-domain",
        "language": "en",
        "offline": True,
        "practiceOnly": True,
        "independentReview": False,
        "portraits": False,
        "reviewedBy": "local-engineering-pack",
        "reviewedAt": "2026-11-23",
        "scoring": {"correct": 100, "incorrect": 0},
        "items": [item(verses, **entry) for entry in ITEMS],
    }
    return finalize(pack)


def main() -> None:
    OUTPUT.write_text(json.dumps(build(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"wrote {OUTPUT}")


if __name__ == "__main__":
    main()
