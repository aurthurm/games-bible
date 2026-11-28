"""Build the remaining local P1 modes from the supplied KJV markdown.

Detective, friend challenges, live quizzes, family profiles, voice, AI, and
payouts are not in this pack. Every quotation is checked against the source.

Authoring rules for this file:

* Verse text is never typed here. `cite()` copies it from the supplied KJV.
* Each item must be answerable from the cited verse(s) alone.
* "Not stated" means the cited verse does not say it. It does not mean the Bible
  never says it.
* Before/after, what-happens-next and timeline items use one book's own telling
  order (book order), never a calendar date.
"""

from __future__ import annotations

import json
import random
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown, unique_span  # noqa: E402
from pack_common import BOOK_IDS, finalize  # noqa: E402
from pack_items import take  # noqa: E402
import content_party  # noqa: E402
import content_word_search  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
OUTPUT = ROOT / "apps" / "mobile" / "assets" / "packs" / "remaining_p1_v1.json"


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


def _flags(extra: dict) -> dict:
    return {
        "withdrawn": extra.get("withdrawn", False),
        "withdrawnReason": extra.get("withdrawn_reason"),
    }


def choose(
    item_id: str,
    prompt: str,
    options: list[str],
    answer: str,
    note: str,
    evidence: list[dict],
    difficulty: int = 2,
    **extra,
) -> dict:
    if answer not in options or len(set(options)) != len(options):
        raise SystemExit(f"{item_id} has a bad option list")
    return {
        "id": item_id,
        "prompt": prompt,
        "options": options,
        "answer": answer,
        "note": note,
        "evidence": evidence,
        "difficulty": difficulty,
        **_flags(extra),
    }


def tf(item_id: str, verse_ref: str, claim: str, answer: str, note: str, evidence: list[dict], difficulty: int = 1, **extra) -> dict:
    return choose(
        item_id,
        f"Using only {verse_ref}, the claim is: {claim}",
        ["True", "False", "Not stated"],
        answer,
        note,
        evidence,
        difficulty,
        **extra,
    )


def typed(item_id: str, prompt: str, answer: str, note: str, evidence: list[dict], aliases: list[str] | None = None, difficulty: int = 2) -> dict:
    return {
        "id": item_id,
        "prompt": prompt,
        "answer": answer,
        "aliases": aliases or [],
        "note": note,
        "evidence": evidence,
        "difficulty": difficulty,
        "withdrawn": False,
        "withdrawnReason": None,
    }


def spell(item_id: str, prompt: str, answer: str, note: str, evidence: list[dict], difficulty: int = 2) -> dict:
    return {
        "id": item_id,
        "prompt": prompt,
        "answer": answer,
        "note": note,
        "evidence": evidence,
        "difficulty": difficulty,
        "withdrawn": False,
        "withdrawnReason": None,
    }


def timeline(item_id: str, prompt: str, steps: list[tuple[str, dict]], note: str, difficulty: int = 2) -> dict:
    """`steps` are listed in the order the book tells them."""
    answer = [text for text, _ in steps]
    options = list(answer)
    rng = random.Random(f"timeline:{item_id}")
    while options == answer:
        rng.shuffle(options)
    return {
        "id": item_id,
        "prompt": prompt,
        "options": options,
        "answer": answer,
        "note": note,
        "evidence": [evidence for _, evidence in steps],
        "difficulty": difficulty,
        "withdrawn": False,
        "withdrawnReason": None,
    }


def repair(item_id: str, ref: str, line: str, changed: str, original: str, others: list[str], note: str, evidence: list[dict], difficulty: int = 2) -> dict:
    prompt = (
        f"Practice line, not a quotation: \u201c{line}\u201d One word was changed. "
        f"Which word does {ref} have in place of \u201c{changed}\u201d?"
    )
    return choose(item_id, prompt, [original, *others], original, note, evidence, difficulty)


def build() -> dict:
    verses = parse_kjv_markdown(SOURCE)

    def v(book: str, chapter: int, verse: int, span: str | None = None) -> dict:
        return cite(verses, book, chapter, verse, span)

    # Genesis
    gen11 = v("Genesis", 1, 1, "the heaven and the earth")
    gen614 = v("Genesis", 6, 14)
    gen610 = v("Genesis", 6, 10)
    gen712 = v("Genesis", 7, 12)
    gen84 = v("Genesis", 8, 4)
    gen811 = v("Genesis", 8, 11)
    gen141 = v("Genesis", 14, 1, "Amraphel")
    sold = v("Genesis", 37, 28, "sold Joseph to the Ishmeelites")
    ruler = v("Genesis", 41, 41, "set thee over all the land of Egypt")
    # Exodus
    bush = v("Exodus", 3, 2)
    sea = v("Exodus", 14, 21)
    timbrel = v("Exodus", 15, 20)
    kill = v("Exodus", 20, 13)
    # Numbers, Joshua
    num121 = v("Numbers", 12, 1)
    jos317 = v("Joshua", 3, 17)
    jos419 = v("Joshua", 4, 19)
    jos620 = v("Joshua", 6, 20)
    # Ruth
    ruth12 = v("Ruth", 1, 2)
    ruth = v("Ruth", 1, 16, "Ruth")
    ruth413 = v("Ruth", 4, 13)
    ruth417 = v("Ruth", 4, 17)
    # Samuel
    sam1613 = v("1 Samuel", 16, 13)
    sam1713 = v("1 Samuel", 17, 13)
    sam1740 = v("1 Samuel", 17, 40)
    sam1749 = v("1 Samuel", 17, 49)
    # Psalms, Proverbs
    shepherd = v("Psalm", 23, 1, "I shall not want")
    prov35 = v("Proverbs", 3, 5)
    # Daniel
    dan16 = v("Daniel", 1, 6)
    dan324 = v("Daniel", 3, 24)
    dan616 = v("Daniel", 6, 16)
    dan617 = v("Daniel", 6, 17)
    dan622 = v("Daniel", 6, 22)
    # Jonah
    jonah = v("Jonah", 1, 17, "a great fish to swallow up Jonah")
    jonah210 = v("Jonah", 2, 10)
    jonah35 = v("Jonah", 3, 5)
    jonah46 = v("Jonah", 4, 6)
    # Gospels and Acts
    mat12 = v("Matthew", 10, 2, "Simon")
    mat1021 = v("Matthew", 1, 21)
    mat21 = v("Matthew", 2, 1)
    mat211 = v("Matthew", 2, 11)
    mat104 = v("Matthew", 10, 4)
    luk27 = v("Luke", 2, 7)
    luk210 = v("Luke", 2, 10)
    luk211 = v("Luke", 2, 11)
    jhn29 = v("John", 2, 9)
    wept = v("John", 11, 35, "Jesus wept")
    acts113 = v("Acts", 1, 13)
    acts93 = v("Acts", 9, 3)
    acts94 = v("Acts", 9, 4)
    acts918 = v("Acts", 9, 18)

    pack = {
        "packId": "remaining-p1",
        "revision": 2,
        "translationId": "kjv-pce-source-v1",
        "editionLabel": "King James Bible, Pure Cambridge Edition (supplied source)",
        "rightsStatus": "public-domain",
        "practiceOnly": True,
        "independentReview": False,
        "scoring": {"correct": 100, "incorrect": 0},
        "reviewedBy": "local-engineering-pack",
        "reviewedAt": "2026-11-23",
        "blocked": [
            {"id": "challenge-a-friend", "reason": "Needs another player and a server."},
            {"id": "live-quiz", "reason": "Needs a host, a room, and a server."},
            {"id": "family-mixed", "reason": "Needs parent-managed profiles."},
        ],
        "games": [
            # ---------------------------------------------------- G06
            {
                "id": "true-false",
                "title": "True, False, or Not Stated?",
                "kind": "choose",
                "roundSize": 3,
                "items": [
                    tf("tf-created", "Genesis 1:1", "God created the heaven and the earth.", "True",
                       "Genesis 1:1 says God created the heaven and the earth.", [gen11], 1),
                    tf("tf-wept", "John 11:35", "Jesus wept.", "True",
                       "John 11:35 is the whole sentence: Jesus wept.", [wept], 1),
                    tf("tf-lions-mouths", "Daniel 6:22",
                       "the speaker says his God sent his angel and shut the lions\u2019 mouths.", "True",
                       "Daniel 6:22 says My God hath sent his angel, and hath shut the lions\u2019 mouths.", [dan622], 2),
                    tf("tf-manger", "Luke 2:7", "the baby was laid in a manger.", "True",
                       "Luke 2:7 says she laid him in a manger.", [luk27], 1),
                    tf("tf-jonah-days", "Jonah 1:17", "Jonah was in the belly of the fish seven days and seven nights.", "False",
                       "Jonah 1:17 says three days and three nights, not seven.", [jonah], 2),
                    tf("tf-steal", "Exodus 20:13", "the verse says, Thou shalt not steal.", "False",
                       "Exodus 20:13 says Thou shalt not kill. It does not say steal.", [kill], 1),
                    tf("tf-dove-fig", "Genesis 8:11", "the dove had a fig leaf in her mouth.", "False",
                       "Genesis 8:11 says an olive leaf, not a fig leaf.", [gen811], 2),
                    tf("tf-sun", "Genesis 1:1", "the sun stood still.", "Not stated",
                       "Not stated means this verse does not say it. Genesis 1:1 does not mention the sun.", [gen11], 1),
                    tf("tf-jericho", "Joshua 6:20", "the wall that fell down flat was the wall of Jericho.", "Not stated",
                       "Joshua 6:20 speaks of the wall and the city but does not name Jericho. Not stated means this verse does not say it.",
                       [jos620], 3),
                    tf("tf-ruth-glean", "Ruth 1:16", "Ruth says she will gather grain in the fields.", "Not stated",
                       "Ruth 1:16 is about going and lodging where the other goes. It does not mention grain or fields.",
                       [ruth], 2),
                    tf(
                        "tf-shepherd-dispute", "Psalm 23:1", "David is my shepherd.", "False",
                        "The line names David in the title and the LORD as the shepherd, so the claim is disputable.",
                        [shepherd], 2,
                        withdrawn=True,
                        withdrawn_reason="The title names David and the next clause names the LORD, so the claim is disputable.",
                    ),
                ],
            },
            # ---------------------------------------------------- G07
            {
                "id": "odd-one-out",
                "title": "Bible Odd One Out",
                "kind": "choose",
                "roundSize": 1,
                "items": [
                    choose(
                        "odd-amraphel",
                        "Who is not named in Matthew 10:2?",
                        ["Simon", "Andrew", "James", "Amraphel"],
                        "Amraphel",
                        "Simon, Andrew, and James are named in Matthew 10:2. Amraphel is a king in Genesis 14:1.",
                        [mat12, gen141],
                        2,
                    ),
                    choose(
                        "odd-noah-sons",
                        "Which name is not among Noah\u2019s sons in Genesis 6:10?",
                        ["Shem", "Ham", "Japheth", "Esau"],
                        "Esau",
                        "Genesis 6:10 names Shem, Ham, and Japheth. Esau is not in that verse.",
                        [gen610],
                        1,
                    ),
                    choose(
                        "odd-naomi-family",
                        "Which name is not in the family of Ruth 1:2?",
                        ["Elimelech", "Naomi", "Mahlon", "Boaz"],
                        "Boaz",
                        "Ruth 1:2 names Elimelech, Naomi, Mahlon, and Chilion. Boaz is not named in that verse.",
                        [ruth12],
                        2,
                    ),
                    choose(
                        "odd-daniel-friends",
                        "Which name is not named in Daniel 1:6?",
                        ["Daniel", "Hananiah", "Mishael", "Zerubbabel"],
                        "Zerubbabel",
                        "Daniel 1:6 names Daniel, Hananiah, Mishael, and Azariah. Zerubbabel is not in that verse.",
                        [dan16],
                        3,
                    ),
                    choose(
                        "odd-jesse-sons",
                        "Which name is not named in 1 Samuel 17:13?",
                        ["Eliab", "Abinadab", "Shammah", "Absalom"],
                        "Absalom",
                        "1 Samuel 17:13 names Eliab, Abinadab, and Shammah as the three sons who went to the battle. Absalom is not in that verse.",
                        [sam1713],
                        3,
                    ),
                    choose(
                        "odd-miriam-aaron",
                        "Which name is not named in Numbers 12:1?",
                        ["Miriam", "Aaron", "Moses", "Gideon"],
                        "Gideon",
                        "Numbers 12:1 names Miriam, Aaron, and Moses. Gideon is not in that verse.",
                        [num121],
                        1,
                    ),
                    choose(
                        "odd-upper-room",
                        "Which name is not named in Acts 1:13?",
                        ["Peter", "Thomas", "Bartholomew", "Barnabas"],
                        "Barnabas",
                        "Acts 1:13 names Peter, Thomas, Bartholomew, and others. Barnabas is not in that verse.",
                        [acts113],
                        2,
                    ),
                    choose(
                        "odd-kings-shinar",
                        "Which name is not named in Genesis 14:1?",
                        ["Arioch", "Chedorlaomer", "Tidal", "Nebuchadnezzar"],
                        "Nebuchadnezzar",
                        "Genesis 14:1 names Amraphel, Arioch, Chedorlaomer, and Tidal. Nebuchadnezzar is not in that verse.",
                        [gen141],
                        3,
                    ),
                ],
            },
            # ---------------------------------------------------- G08
            {
                "id": "before-after",
                "title": "Before or After?",
                "kind": "choose",
                "roundSize": 1,
                "items": [
                    choose(
                        "order-joseph",
                        "In Genesis, in the story of Joseph, which does the book tell first?",
                        ["Joseph is sold to the Ishmeelites", "Pharaoh sets Joseph over all the land of Egypt"],
                        "Joseph is sold to the Ishmeelites",
                        "Genesis tells the sale in chapter 37 and Pharaoh's words in chapter 41. This uses book order, not a date.",
                        [sold, ruler],
                        1,
                    ),
                    choose(
                        "order-ark",
                        "In Genesis, in the story of the ark, which does the book tell first?",
                        ["The ark rests upon the mountains of Ararat", "A dove comes back with an olive leaf"],
                        "The ark rests upon the mountains of Ararat",
                        "Genesis 8:4 comes before Genesis 8:11. This uses book order, not a date.",
                        [gen84, gen811],
                        2,
                    ),
                    choose(
                        "order-exodus-bush",
                        "In Exodus, which does the book tell first?",
                        ["A bush burns with fire and is not consumed", "The waters of the sea are divided"],
                        "A bush burns with fire and is not consumed",
                        "Exodus 3:2 comes before Exodus 14:21. This uses book order, not a date.",
                        [bush, sea],
                        1,
                    ),
                    choose(
                        "order-jonah-fish",
                        "In Jonah, which does the book tell first?",
                        ["A great fish swallows Jonah", "The people of Nineveh proclaim a fast"],
                        "A great fish swallows Jonah",
                        "Jonah 1:17 comes before Jonah 3:5. This uses book order, not a date.",
                        [jonah, jonah35],
                        1,
                    ),
                    choose(
                        "order-daniel-fire",
                        "In Daniel, which does the book tell first?",
                        [
                            "Nebuchadnezzar asks about three men cast into the fire",
                            "A stone is laid on the mouth of the den and the king seals it",
                        ],
                        "Nebuchadnezzar asks about three men cast into the fire",
                        "Daniel 3:24 comes before Daniel 6:17. This uses book order, not a date.",
                        [dan324, dan617],
                        2,
                    ),
                    choose(
                        "order-joshua-jordan",
                        "In Joshua, which does the book tell first?",
                        ["All the Israelites pass over Jordan on dry ground", "The wall falls down flat"],
                        "All the Israelites pass over Jordan on dry ground",
                        "Joshua 3:17 comes before Joshua 6:20. This uses book order, not a date.",
                        [jos317, jos620],
                        2,
                    ),
                    choose(
                        "order-david",
                        "In 1 Samuel, which does the book tell first?",
                        ["Samuel anoints David with the horn of oil", "David strikes the Philistine with a stone"],
                        "Samuel anoints David with the horn of oil",
                        "1 Samuel 16:13 comes before 1 Samuel 17:49. This uses book order, not a date.",
                        [sam1613, sam1749],
                        2,
                    ),
                    choose(
                        "order-matthew",
                        "In Matthew, which does the book tell first?",
                        ["Wise men come from the east to Jerusalem", "The names of the twelve apostles are given"],
                        "Wise men come from the east to Jerusalem",
                        "Matthew 2:1 comes before Matthew 10:2. This uses book order, not a date.",
                        [mat21, mat12],
                        2,
                    ),
                    choose(
                        "order-john-cana",
                        "In John, which does the book tell first?",
                        ["The ruler of the feast tastes the water that was made wine", "Jesus wept"],
                        "The ruler of the feast tastes the water that was made wine",
                        "John 2:9 comes before John 11:35. This uses book order, not a date.",
                        [jhn29, wept],
                        1,
                    ),
                ],
            },
            # ---------------------------------------------------- G09
            {
                "id": "missing-name",
                "title": "Missing Name",
                "kind": "choose",
                "roundSize": 1,
                "items": [
                    choose(
                        "name-ruth",
                        "And ____ said, Intreat me not to leave thee.",
                        ["Ruth", "Orpah", "Naomi", "Boaz"],
                        "Ruth",
                        "Ruth 1:16 says And Ruth said.",
                        [ruth],
                        1,
                    ),
                    choose(
                        "name-saul-voice",
                        "And he fell to the earth, and heard a voice saying unto him, ____, ____, why persecutest thou me?",
                        ["Saul", "Silas", "Stephen", "Barnabas"],
                        "Saul",
                        "Acts 9:4 says Saul, Saul, why persecutest thou me?",
                        [acts94],
                        1,
                    ),
                    choose(
                        "name-daniel-den",
                        "Then the king commanded, and they brought ____, and cast him into the den of lions.",
                        ["Daniel", "Shadrach", "Joseph", "Jeremiah"],
                        "Daniel",
                        "Daniel 6:16 says they brought Daniel, and cast him into the den of lions.",
                        [dan616],
                        1,
                    ),
                    choose(
                        "name-moses-sea",
                        "And ____ stretched out his hand over the sea; and the LORD caused the sea to go back by a strong east wind all that night.",
                        ["Moses", "Aaron", "Joshua", "Pharaoh"],
                        "Moses",
                        "Exodus 14:21 says And Moses stretched out his hand over the sea.",
                        [sea],
                        1,
                    ),
                    choose(
                        "name-city-of-david",
                        "For unto you is born this day in the city of ____ a Saviour, which is Christ the Lord.",
                        ["David", "Abraham", "Solomon", "Herod"],
                        "David",
                        "Luke 2:11 says in the city of David a Saviour.",
                        [luk211],
                        2,
                    ),
                    choose(
                        "name-david-stone",
                        "And ____ put his hand in his bag, and took thence a stone, and slang it, and smote the Philistine in his forehead.",
                        ["David", "Jonathan", "Saul", "Samuel"],
                        "David",
                        "1 Samuel 17:49 says And David put his hand in his bag.",
                        [sam1749],
                        2,
                    ),
                    choose(
                        "name-noah-dove",
                        "The dove came in to him in the evening, with an olive leaf in her mouth, so ____ knew that the waters were abated from off the earth.",
                        ["Noah", "Abraham", "Lot", "Shem"],
                        "Noah",
                        "Genesis 8:11 says so Noah knew that the waters were abated.",
                        [gen811],
                        2,
                    ),
                    choose(
                        "name-judas",
                        "Simon the Canaanite, and ____ Iscariot, who also betrayed him.",
                        ["Judas", "Peter", "Thomas", "Philip"],
                        "Judas",
                        "Matthew 10:4 says Judas Iscariot, who also betrayed him.",
                        [mat104],
                        2,
                    ),
                ],
            },
            # ---------------------------------------------------- G16
            {
                "id": "verse-repair",
                "title": "Verse Repair",
                "kind": "choose",
                "roundSize": 1,
                "items": [
                    repair("repair-earth", "Genesis 1:1", "In the beginning God created the heaven and the sky.", "sky",
                           "earth", ["sea", "moon", "stars"],
                           "Genesis 1:1 says the heaven and the earth.", [gen11], 1),
                    repair("repair-wept", "John 11:35", "Jesus laughed.", "laughed",
                           "wept", ["slept", "prayed", "sang"],
                           "John 11:35 is the whole sentence: Jesus wept.", [wept], 1),
                    repair("repair-fish", "Jonah 1:17", "Now the LORD had prepared a great bird to swallow up Jonah.", "bird",
                           "fish", ["serpent", "lion", "eagle"],
                           "Jonah 1:17 says a great fish to swallow up Jonah.", [jonah], 2),
                    repair("repair-kill", "Exodus 20:13", "Thou shalt not steal.", "steal",
                           "kill", ["covet", "lie", "hate"],
                           "Exodus 20:13 says Thou shalt not kill.", [kill], 1),
                    repair("repair-angel", "Daniel 6:22", "My God hath sent his prophet, and hath shut the lions\u2019 mouths.", "prophet",
                           "angel", ["servant", "king", "priest"],
                           "Daniel 6:22 says My God hath sent his angel.", [dan622], 2),
                    repair("repair-manger", "Luke 2:7", "And she laid him in a house; because there was no room for them in the inn.", "house",
                           "manger", ["basket", "cradle", "bed"],
                           "Luke 2:7 says laid him in a manger.", [luk27], 2),
                    repair("repair-five", "1 Samuel 17:40", "And he took his staff in his hand, and chose him ten smooth stones out of the brook.", "ten",
                           "five", ["three", "seven", "twelve"],
                           "1 Samuel 17:40 says chose him five smooth stones out of the brook.", [sam1740], 2),
                    repair("repair-shepherd", "Psalm 23:1", "The LORD is my king; I shall not want.", "king",
                           "shepherd", ["rock", "light", "keeper"],
                           "Psalm 23:1 says The LORD is my shepherd; I shall not want.", [shepherd], 2),
                    repair("repair-wall", "Joshua 6:20", "The people shouted with a great shout, that the tower fell down flat.", "tower",
                           "wall", ["gate", "house", "pillar"],
                           "Joshua 6:20 says that the wall fell down flat.", [jos620], 3),
                ],
            },
            # ---------------------------------------------------- G27
            {
                "id": "what-happens-next",
                "title": "What Happens Next?",
                "kind": "choose",
                "roundSize": 1,
                "items": [
                    choose(
                        "next-joseph",
                        "Genesis has told that Joseph was sold to the Ishmeelites. Which does the same book tell later?",
                        [
                            "Pharaoh sets Joseph over all the land of Egypt",
                            "The wall of Jericho falls down flat",
                            "A great fish swallows Joseph",
                            "Moses stretches out his hand over the sea",
                        ],
                        "Pharaoh sets Joseph over all the land of Egypt",
                        "Genesis 41:41 comes after Genesis 37:28. The other events are told in other books.",
                        [sold, ruler],
                        1,
                    ),
                    choose(
                        "next-ark",
                        "Genesis has told that the ark rested upon the mountains of Ararat. Which does the same book tell later?",
                        [
                            "A dove comes back with an olive leaf",
                            "Daniel is cast into the den of lions",
                            "The people of Nineveh proclaim a fast",
                            "David strikes the Philistine with a stone",
                        ],
                        "A dove comes back with an olive leaf",
                        "Genesis 8:11 comes after Genesis 8:4. The other events are told in other books.",
                        [gen84, gen811],
                        2,
                    ),
                    choose(
                        "next-bush",
                        "Exodus has told that a bush burned with fire and was not consumed. Which does the same book tell later?",
                        [
                            "The LORD causes the sea to go back and the waters are divided",
                            "A great fish swallows Jonah",
                            "The wall of Jericho falls down flat",
                            "Samuel anoints David with the horn of oil",
                        ],
                        "The LORD causes the sea to go back and the waters are divided",
                        "Exodus 14:21 comes after Exodus 3:2. The other events are told in other books.",
                        [bush, sea],
                        2,
                    ),
                    choose(
                        "next-jonah-fish",
                        "Jonah has told that a great fish swallowed Jonah. Which does the same book tell later?",
                        [
                            "The people of Nineveh believe God and proclaim a fast",
                            "The ark rests upon the mountains of Ararat",
                            "The wall of Jericho falls down flat",
                            "Daniel is cast into the den of lions",
                        ],
                        "The people of Nineveh believe God and proclaim a fast",
                        "Jonah 3:5 comes after Jonah 1:17. The other events are told in other books.",
                        [jonah, jonah35],
                        1,
                    ),
                    choose(
                        "next-daniel-den",
                        "Daniel has told that the king had Daniel cast into the den of lions. Which does the same book tell later?",
                        [
                            "God sends his angel and shuts the lions\u2019 mouths",
                            "The lions devour Daniel at once",
                            "The king says Daniel must be cast into the sea",
                            "Daniel leaves Babylon before the night is over",
                        ],
                        "God sends his angel and shuts the lions\u2019 mouths",
                        "Daniel 6:22 comes after Daniel 6:16. It says the lions have not hurt him.",
                        [dan616, dan622],
                        2,
                    ),
                    choose(
                        "next-jordan",
                        "Joshua has told that all the Israelites passed over Jordan on dry ground. Which does the same book tell later?",
                        [
                            "The wall falls down flat and the people take the city",
                            "A dove comes back with an olive leaf",
                            "A great fish swallows Jonah",
                            "Samuel anoints David with the horn of oil",
                        ],
                        "The wall falls down flat and the people take the city",
                        "Joshua 6:20 comes after Joshua 3:17. The other events are told in other books.",
                        [jos317, jos620],
                        2,
                    ),
                    choose(
                        "next-david-anointed",
                        "1 Samuel has told that Samuel anointed David in the midst of his brethren. Which does the same book tell later?",
                        [
                            "David strikes the Philistine in his forehead with a stone",
                            "A dove comes back with an olive leaf",
                            "The people of Nineveh proclaim a fast",
                            "The wall of Jericho falls down flat",
                        ],
                        "David strikes the Philistine in his forehead with a stone",
                        "1 Samuel 17:49 comes after 1 Samuel 16:13. The other events are told in other books.",
                        [sam1613, sam1749],
                        2,
                    ),
                    choose(
                        "next-manger",
                        "Luke has told that the baby was laid in a manger. Which does the same book tell later?",
                        [
                            "The angel says, Fear not, I bring you good tidings of great joy",
                            "The wall of Jericho falls down flat",
                            "Daniel is cast into the den of lions",
                            "The ark rests upon the mountains of Ararat",
                        ],
                        "The angel says, Fear not, I bring you good tidings of great joy",
                        "Luke 2:10 comes after Luke 2:7. The other events are told in other books.",
                        [luk27, luk210],
                        2,
                    ),
                    choose(
                        "next-saul-voice",
                        "Acts has told that Saul heard a voice saying, Saul, Saul, why persecutest thou me? Which does the same book tell later?",
                        [
                            "Something like scales falls from his eyes and he receives sight",
                            "A great fish swallows Saul",
                            "The wall of Jericho falls down flat",
                            "Daniel is cast into the den of lions",
                        ],
                        "Something like scales falls from his eyes and he receives sight",
                        "Acts 9:18 comes after Acts 9:4. The other events are told in other books.",
                        [acts94, acts918],
                        2,
                    ),
                ],
            },
            # ---------------------------------------------------- G25
            {
                "id": "build-the-timeline",
                "title": "Build the Timeline",
                "kind": "order",
                "roundSize": 1,
                "items": [
                    timeline(
                        "timeline-genesis",
                        "Put these events about the creation and Joseph in the order Genesis tells them.",
                        [
                            ("God created the heaven and the earth", gen11),
                            ("Joseph is sold to the Ishmeelites", sold),
                            ("Pharaoh sets Joseph over all the land of Egypt", ruler),
                        ],
                        "The order is Genesis 1, then chapter 37, then chapter 41. This is book order, not a calendar date.",
                        1,
                    ),
                    timeline(
                        "timeline-flood",
                        "Put these events about the flood in the order Genesis tells them.",
                        [
                            ("The command is given: Make thee an ark of gopher wood", gen614),
                            ("The rain is upon the earth forty days and forty nights", gen712),
                            ("The ark rests upon the mountains of Ararat", gen84),
                            ("A dove comes back with an olive leaf", gen811),
                        ],
                        "The order is Genesis 6:14, 7:12, 8:4, then 8:11. This is book order, not a calendar date.",
                        2,
                    ),
                    timeline(
                        "timeline-exodus",
                        "Put these in the order Exodus tells them.",
                        [
                            ("A bush burns with fire and is not consumed", bush),
                            ("The waters of the sea are divided", sea),
                            ("Miriam takes a timbrel in her hand", timbrel),
                            ("The command is given: Thou shalt not kill", kill),
                        ],
                        "The order is Exodus 3:2, 14:21, 15:20, then 20:13. This is book order, not a calendar date.",
                        2,
                    ),
                    timeline(
                        "timeline-jonah",
                        "Put these in the order Jonah tells them.",
                        [
                            ("A great fish swallows Jonah", jonah),
                            ("The LORD speaks to the fish and it vomits out Jonah", jonah210),
                            ("The people of Nineveh believe God and proclaim a fast", jonah35),
                            ("The LORD God prepares a gourd over Jonah", jonah46),
                        ],
                        "The order is Jonah 1:17, 2:10, 3:5, then 4:6. This is book order, not a calendar date.",
                        2,
                    ),
                    timeline(
                        "timeline-daniel",
                        "Put these in the order Daniel tells them.",
                        [
                            ("Nebuchadnezzar asks about three men cast into the fire", dan324),
                            ("Daniel is cast into the den of lions", dan616),
                            ("A stone is laid on the mouth of the den", dan617),
                            ("His God sends his angel and shuts the lions\u2019 mouths", dan622),
                        ],
                        "The order is Daniel 3:24, 6:16, 6:17, then 6:22. This is book order, not a calendar date.",
                        3,
                    ),
                    timeline(
                        "timeline-ruth",
                        "Put these in the order Ruth tells them.",
                        [
                            ("A family comes into the country of Moab", ruth12),
                            ("Ruth says, Intreat me not to leave thee", ruth),
                            ("Boaz takes Ruth and she is his wife", ruth413),
                            ("The women name the son Obed", ruth417),
                        ],
                        "The order is Ruth 1:2, 1:16, 4:13, then 4:17. This is book order, not a calendar date.",
                        2,
                    ),
                    timeline(
                        "timeline-joshua",
                        "Put these in the order Joshua tells them.",
                        [
                            ("The priests stand on dry ground in the midst of Jordan", jos317),
                            ("The people encamp in Gilgal", jos419),
                            ("The wall falls down flat", jos620),
                        ],
                        "The order is Joshua 3:17, 4:19, then 6:20. This is book order, not a calendar date.",
                        2,
                    ),
                    timeline(
                        "timeline-samuel",
                        "Put these in the order 1 Samuel tells them.",
                        [
                            ("Samuel anoints David with the horn of oil", sam1613),
                            ("Three eldest sons of Jesse follow Saul to the battle", sam1713),
                            ("David chooses five smooth stones out of the brook", sam1740),
                            ("David strikes the Philistine with a stone", sam1749),
                        ],
                        "The order is 1 Samuel 16:13, 17:13, 17:40, then 17:49. This is book order, not a calendar date.",
                        3,
                    ),
                    timeline(
                        "timeline-matthew",
                        "Put these in the order Matthew tells them.",
                        [
                            ("A son is foretold: thou shalt call his name JESUS", mat1021),
                            ("Wise men come from the east to Jerusalem", mat21),
                            ("The wise men present gold, frankincense, and myrrh", mat211),
                            ("The names of the twelve apostles are given", mat12),
                        ],
                        "The order is Matthew 1:21, 2:1, 2:11, then 10:2. This is book order, not a calendar date.",
                        3,
                    ),
                ],
            },
            # ---------------------------------------------------- G35
            {
                "id": "spot-invented",
                "title": "Spot the Invented Detail",
                "kind": "choose",
                "roundSize": 1,
                "items": [
                    choose(
                        "invented-sun",
                        "Genesis 1:1 is on screen. Which detail is not in that verse?",
                        ["In the beginning", "the heaven and the earth", "the sun stood still", "God created"],
                        "the sun stood still",
                        "Genesis 1:1 does not mention the sun. The other words are in the verse.",
                        [gen11],
                        1,
                    ),
                    choose(
                        "invented-jonah-boat",
                        "Jonah 1:17 is on screen. Which detail is not in that verse?",
                        ["a great fish", "three days and three nights", "the belly of the fish", "a boat waiting on the shore"],
                        "a boat waiting on the shore",
                        "Jonah 1:17 has the great fish, the belly, and three days and three nights. It does not mention a boat.",
                        [jonah],
                        1,
                    ),
                    choose(
                        "invented-daniel-sword",
                        "Daniel 6:16 is on screen. Which detail is not in that verse?",
                        ["the king commanded", "the den of lions", "Thy God whom thou servest continually", "Daniel was given a sword"],
                        "Daniel was given a sword",
                        "Daniel 6:16 does not say Daniel was given a sword. The other details are in the verse.",
                        [dan616],
                        2,
                    ),
                    choose(
                        "invented-manger-donkey",
                        "Luke 2:7 is on screen. Which detail is not in that verse?",
                        ["her firstborn son", "swaddling clothes", "no room in the inn", "a donkey stood nearby"],
                        "a donkey stood nearby",
                        "Luke 2:7 has the firstborn son, swaddling clothes, the manger, and no room in the inn. It does not mention a donkey.",
                        [luk27],
                        1,
                    ),
                    choose(
                        "invented-ark-sails",
                        "Genesis 6:14 is on screen. Which detail is not in that verse?",
                        ["an ark of gopher wood", "rooms in the ark", "pitch within and without", "sails of linen"],
                        "sails of linen",
                        "Genesis 6:14 has gopher wood, rooms, and pitch within and without. It does not mention sails.",
                        [gen614],
                        2,
                    ),
                    choose(
                        "invented-jericho-king",
                        "Joshua 6:20 is on screen. Which detail is not in that verse?",
                        ["the priests blew with the trumpets", "the people shouted with a great shout", "the wall fell down flat", "the king of the city surrendered"],
                        "the king of the city surrendered",
                        "Joshua 6:20 does not say a king surrendered. The other details are in the verse.",
                        [jos620],
                        2,
                    ),
                    choose(
                        "invented-damascus-earthquake",
                        "Acts 9:3 and Acts 9:4 are on screen. Which detail is not in those verses?",
                        ["near Damascus", "a light from heaven", "he fell to the earth", "a great earthquake shook the road"],
                        "a great earthquake shook the road",
                        "Acts 9:3-4 have Damascus, the light from heaven, and his fall to the earth. They do not mention an earthquake.",
                        [acts93, acts94],
                        2,
                    ),
                    choose(
                        "invented-ruth-land",
                        "Ruth 1:16 is on screen. Which detail is not in that verse?",
                        ["whither thou goest, I will go", "where thou lodgest, I will lodge", "thy people shall be my people", "thy land shall be my land"],
                        "thy land shall be my land",
                        "Ruth 1:16 says thy people shall be my people, and thy God my God. It does not say thy land shall be my land.",
                        [ruth],
                        3,
                    ),
                    choose(
                        "invented-sea-forty",
                        "Exodus 14:21 is on screen. Which detail is not in that verse?",
                        ["Moses stretched out his hand over the sea", "a strong east wind all that night", "the waters were divided", "the east wind blew for forty days"],
                        "the east wind blew for forty days",
                        "Exodus 14:21 says a strong east wind all that night, not forty days.",
                        [sea],
                        3,
                    ),
                ],
            },
            # ---------------------------------------------------- G14
            {
                "id": "word-guess",
                "title": "Bible Word Guess",
                "kind": "type",
                "roundSize": 1,
                "items": [
                    typed("guess-want", "I shall not ____.", "want",
                          "Psalm 23:1 says I shall not want.", [shepherd], difficulty=1),
                    typed("guess-wept", "Jesus ____.", "wept",
                          "John 11:35 is the whole sentence: Jesus wept.", [wept], difficulty=1),
                    typed("guess-created", "In the beginning God ____ the heaven and the earth.", "created",
                          "Genesis 1:1 says God created the heaven and the earth.", [gen11], difficulty=1),
                    typed("guess-kill", "Thou shalt not ____.", "kill",
                          "Exodus 20:13 says Thou shalt not kill.", [kill], difficulty=1),
                    typed("guess-intreat", "____ me not to leave thee, or to return from following after thee.", "Intreat",
                          "Ruth 1:16 says Intreat me not to leave thee. The modern spelling Entreat is also accepted.",
                          [ruth], aliases=["Entreat"], difficulty=2),
                    typed("guess-saviour", "For unto you is born this day in the city of David a ____, which is Christ the Lord.", "Saviour",
                          "Luke 2:11 says a Saviour. The spelling Savior is also accepted.",
                          [luk211], aliases=["Savior"], difficulty=2),
                    typed("guess-nights", "And Jonah was in the belly of the fish three days and three ____.", "nights",
                          "Jonah 1:17 says three days and three nights.", [jonah], difficulty=2),
                    typed("guess-heart", "Trust in the LORD with all thine ____; and lean not unto thine own understanding.", "heart",
                          "Proverbs 3:5 says Trust in the LORD with all thine heart.", [prov35], difficulty=2),
                    typed("guess-mouths", "My God hath sent his angel, and hath shut the lions\u2019 ____, that they have not hurt me.", "mouths",
                          "Daniel 6:22 says hath shut the lions\u2019 mouths.", [dan622], difficulty=3),
                ],
            },
            # ---------------------------------------------------- G15
            {
                "id": "name-unscrambler",
                "title": "Name Unscrambler",
                "kind": "spell",
                "roundSize": 1,
                "items": [
                    spell("spell-jonah", "Spell the name of the person a great fish swallows.", "Jonah",
                          "Jonah 1:17 names Jonah.", [jonah], 1),
                    spell("spell-daniel", "Spell the name of the man the king had cast into the den of lions.", "Daniel",
                          "Daniel 6:16 says they brought Daniel, and cast him into the den of lions.", [dan616], 1),
                    spell("spell-moses", "Spell the name of the man who stretched out his hand over the sea.", "Moses",
                          "Exodus 14:21 says And Moses stretched out his hand over the sea.", [sea], 1),
                    spell("spell-david", "Spell the name of the one who took a stone from his bag and slang it at the Philistine.", "David",
                          "1 Samuel 17:49 says And David put his hand in his bag.", [sam1749], 1),
                    spell("spell-saul", "Spell the name the voice calls twice to the man who fell to the earth near Damascus.", "Saul",
                          "Acts 9:4 says Saul, Saul, why persecutest thou me?", [acts93, acts94], 2),
                    spell("spell-obed", "Spell the name the neighbour women gave to the son born to Naomi, the father of Jesse.", "Obed",
                          "Ruth 4:17 says they called his name Obed: he is the father of Jesse.", [ruth417], 3),
                    spell("spell-judas", "Spell the first name of the apostle Matthew 10:4 says also betrayed him.", "Judas",
                          "Matthew 10:4 says Judas Iscariot, who also betrayed him.", [mat104], 2),
                    spell("spell-noah", "Spell the name of the man who knew the waters were abated when the dove came with an olive leaf.", "Noah",
                          "Genesis 8:11 says so Noah knew that the waters were abated.", [gen811], 2),
                ],
            },
            *take(content_word_search.games(verses) + content_party.games(verses), "word-search", "charades"),
        ],
    }
    return finalize(pack)


def main() -> None:
    OUTPUT.write_text(json.dumps(build(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"wrote {OUTPUT}")


if __name__ == "__main__":
    main()
