"""Build Who Knows the Chapter? from the supplied KJV markdown.

The round is open book: the chapter stays on screen. Each question has one
answer, and that answer's span occurs once in the cited verse. The prompt
does not contain the answer. A withdrawn chapter is not dealt.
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

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
OUTPUT = ROOT / "apps" / "mobile" / "assets" / "packs" / "who_knows_the_chapter_v1.json"
QUESTIONS_PER_CHAPTER = 10
MAX_PER_VERSE = 3
COMMON_WORDS = {"about", "after", "before", "which", "these", "those", "their", "there", "while", "where", "other", "every", "shall"}


def has_word(text: str, word: str) -> bool:
    return re.search(rf"(?<!\w){re.escape(word)}(?!\w)", text, re.IGNORECASE) is not None


def chapter_length(verses: dict, book: str, chapter: int) -> int:
    numbers = sorted(key[2] for key in verses if key[0] == book and key[1] == chapter)
    if not numbers or numbers != list(range(1, len(numbers) + 1)):
        raise SystemExit(f"{book} {chapter} is not in the source or has a gap")
    return len(numbers)


def verse_entry(verses: dict, book: str, chapter: int, verse: int) -> dict:
    text = verses[(book, chapter, verse)]
    book_id = BOOK_IDS[book]
    return {
        "verse": verse,
        "reference": f"{book} {chapter}:{verse}",
        "verseId": f"kjv-pce-source-v1:{book_id}.{chapter}.{verse}",
        "text": text,
    }


def question(
    verses: dict,
    *,
    question_id: str,
    prompt: str,
    options: list[str],
    answer: str,
    book: str,
    chapter: int,
    verse: int,
    span: str | None = None,
) -> dict:
    span = answer if span is None else span
    if answer not in options or options.count(answer) != 1:
        raise SystemExit(f"{question_id} answer must be one option")
    if len(options) != 4 or len(set(options)) != 4:
        raise SystemExit(f"{question_id} needs four different options")
    if has_word(prompt, answer):
        raise SystemExit(f"{question_id} prompt contains the answer")
    for word in re.findall(r"[A-Za-z]+", answer):
        if len(word) >= 5 and word.lower() not in COMMON_WORDS and has_word(prompt, word):
            raise SystemExit(f"{question_id} prompt contains the answer word {word!r}")
    if span != answer:
        raise SystemExit(f"{question_id} span is not the answer")
    text = verses[(book, chapter, verse)]
    start, end = unique_span(text, span)
    cited = verse_entry(verses, book, chapter, verse)
    cited["spanStart"] = start
    cited["spanEnd"] = end
    return {
        "id": question_id,
        "prompt": prompt,
        "options": options,
        "answer": answer,
        "evidence": cited,
    }


def chapter_item(
    verses: dict,
    *,
    item_id: str,
    book: str,
    chapter: int,
    verse_count: int,
    questions: list[dict],
    withdrawn: bool = False,
    withdrawn_reason: str | None = None,
) -> dict:
    if verse_count != chapter_length(verses, book, chapter):
        raise SystemExit(f"{item_id} verse count does not match the source")
    verses_out = [verse_entry(verses, book, chapter, number) for number in range(1, verse_count + 1)]
    if withdrawn and not withdrawn_reason:
        raise SystemExit(f"{item_id} needs a withdrawn reason")
    if not withdrawn:
        if len(questions) != QUESTIONS_PER_CHAPTER:
            raise SystemExit(f"{item_id} needs exactly {QUESTIONS_PER_CHAPTER} questions")
        per_verse: dict[int, int] = {}
        for entry in questions:
            number = entry["evidence"]["verse"]
            per_verse[number] = per_verse.get(number, 0) + 1
        if max(per_verse.values()) > MAX_PER_VERSE:
            raise SystemExit(f"{item_id} asks more than {MAX_PER_VERSE} questions on one verse")
        if len({entry["prompt"] for entry in questions}) != len(questions):
            raise SystemExit(f"{item_id} repeats a prompt")
        if len({entry["id"] for entry in questions}) != len(questions):
            raise SystemExit(f"{item_id} repeats a question id")
    return {
        "id": item_id,
        "reference": f"{book} {chapter}",
        "book": book,
        "chapter": chapter,
        "withdrawn": withdrawn,
        "withdrawnReason": withdrawn_reason,
        "verses": verses_out,
        "questions": questions,
    }


def chapter_from_rows(
    verses: dict,
    *,
    item_id: str,
    book: str,
    chapter: int,
    rows: list[tuple[str, int, str, str, list[str]]],
) -> dict:
    questions = [
        question(
            verses,
            question_id=f"{item_id}-{slug}",
            prompt=prompt,
            options=[answer, *wrong],
            answer=answer,
            book=book,
            chapter=chapter,
            verse=verse,
        )
        for slug, verse, prompt, answer, wrong in rows
    ]
    return chapter_item(
        verses,
        item_id=item_id,
        book=book,
        chapter=chapter,
        verse_count=chapter_length(verses, book, chapter),
        questions=questions,
    )


CHAPTERS: list[tuple[str, str, int, list[tuple[str, int, str, str, list[str]]]]] = [
    (
        "psa-23",
        "Psalm",
        23,
        [
            ("shepherd", 1, "Who does this chapter call my shepherd?", "The LORD", ["David", "Moses", "Aaron"]),
            ("pastures", 2, "In what does he make me to lie down?", "green pastures", ["the still waters", "the valley", "a tent"]),
            ("waters", 2, "He leadeth me beside which place?", "the still waters", ["the Jordan", "the valley", "the Red Sea"]),
            ("soul", 3, "What does he restore?", "my soul", ["my strength", "my youth", "my kingdom"]),
            ("paths", 3, "He leadeth me in the paths of what?", "righteousness", ["peace", "truth", "mercy"]),
            ("evil", 4, "Though I walk through the valley of the shadow of death, I will fear no what?", "evil", ["darkness", "hunger", "sickness"]),
            ("table", 5, "What is prepared before me in the presence of mine enemies?", "a table", ["a cup", "oil", "a rod"]),
            ("oil", 5, "With what dost thou anoint my head?", "oil", ["wine", "water", "balm"]),
            ("mercy", 6, "What shall follow me all the days of my life?", "goodness and mercy", ["peace and joy", "wisdom and strength", "grace and truth"]),
            ("house", 6, "Where does the singer dwell for ever?", "the house of the LORD", ["a tent", "a mountain", "a palace"]),
        ],
    ),
    (
        "ruth-1",
        "Ruth",
        1,
        [
            ("famine", 1, "What came upon the land in the days when the judges ruled?", "a famine", ["a flood", "a plague", "a war"]),
            ("husband", 3, "What was the name of Naomi’s husband?", "Elimelech", ["Mahlon", "Chilion", "Boaz"]),
            ("years", 4, "How long did they dwell in Moab after the sons took wives of the women of Moab?", "about ten years", ["about five years", "about seven years", "about twenty years"]),
            ("bread", 6, "What had Naomi heard that the LORD had given his people?", "bread", ["rain", "wine", "honey"]),
            ("return", 8, "Where did Naomi tell each of her daughters in law to return?", "her mother’s house", ["the city of Bethlehem", "the house of Elimelech", "her sister’s house"]),
            ("clave", 14, "Which daughter in law clave unto her mother in law?", "Ruth", ["Orpah", "Mara", "Naomi"]),
            ("buried", 17, "Ruth said, Where thou diest, will I die, and there will I be what?", "buried", ["mourned", "remembered", "honoured"]),
            ("mara", 20, "What name did Naomi ask to be called, instead of Naomi?", "Mara", ["Orpah", "Elimelech", "Ephrath"]),
            ("empty", 21, "Naomi said she went out full, and the LORD had brought her home again in what state?", "empty", ["poor", "weary", "naked"]),
            ("harvest", 22, "At the beginning of what did Naomi and Ruth come to Bethlehem?", "barley harvest", ["wheat harvest", "the vintage", "the feast of weeks"]),
        ],
    ),
    (
        "jon-1",
        "Jonah",
        1,
        [
            ("father", 1, "Whose son was Jonah?", "Amittai", ["Amoz", "Hilkiah", "Nathan"]),
            ("city", 2, "To which great city was Jonah told to go?", "Nineveh", ["Tarshish", "Joppa", "Babylon"]),
            ("ship", 3, "At which place did Jonah find a ship?", "Joppa", ["Nineveh", "Sidon", "Tyre"]),
            ("wind", 4, "What did the LORD send out into the sea, so that there was a mighty tempest?", "a great wind", ["a great flood", "a great fire", "a great rain"]),
            ("asleep", 5, "Where was Jonah while the mariners cried every man unto his god?", "the sides of the ship", ["the deck of the ship", "a little boat", "the cabin of the shipmaster"]),
            ("sleeper", 6, "What did the shipmaster call Jonah?", "O sleeper", ["O prophet", "O stranger", "O fool"]),
            ("people", 9, "What people did Jonah say he belonged to?", "an Hebrew", ["a Moabite", "an Ammonite", "a Philistine"]),
            ("calm", 12, "What did Jonah tell the men to do with him, so that the sea might be calm?", "cast me forth into the sea", ["carry me back to Joppa", "leave me on the shore", "set me down upon the land"]),
            ("blood", 14, "What did the men pray the LORD not to lay upon them?", "innocent blood", ["a great curse", "the wrath of the sea", "the sins of the ship"]),
            ("days", 17, "How long was Jonah in the belly of the fish?", "three days and three nights", ["seven days", "forty days and forty nights", "one day and one night"]),
        ],
    ),
    (
        "est-4",
        "Esther",
        4,
        [
            ("clothing", 1, "When Mordecai perceived all that was done, what did he put on?", "sackcloth with ashes", ["a royal robe", "his best raiment", "a garment of purple"]),
            ("mourning", 3, "Among which people was there great mourning in every province where the decree came?", "the Jews", ["the Persians", "the Medes", "the king’s servants"]),
            ("chamberlain", 5, "Whom did Esther call, one of the king’s chamberlains, to go to Mordecai?", "Hatach", ["Haman", "Hegai", "Bigthan"]),
            ("money", 7, "Who had promised to pay money to the king’s treasuries for the destruction of the Jews?", "Haman", ["Hatach", "Mordecai", "Hegai"]),
            ("decree", 8, "At which place was the decree to destroy the Jews given?", "Shushan", ["Babylon", "Jerusalem", "Nineveh"]),
            ("sceptre", 11, "What must the king hold out to one who comes in unbidden, that he may live?", "the golden sceptre", ["the silver trumpet", "his signet ring", "the royal crown"]),
            ("uncalled", 11, "For how many days had Esther not been called to come in unto the king?", "thirty days", ["seven days", "ten days", "forty days"]),
            ("escape", 13, "Where did Mordecai tell Esther not to think she would escape more than all the Jews?", "in the king’s house", ["in the provinces", "in the street of the city", "in the inner court"]),
            ("deliverance", 14, "If Esther held her peace, what did Mordecai say would arise to the Jews from another place?", "enlargement and deliverance", ["mercy and peace", "wealth and honour", "law and judgment"]),
            ("fast", 16, "For how long did Esther ask the Jews to go without eating or drinking?", "three days", ["one day", "seven days", "forty days"]),
        ],
    ),
    (
        "dan-6",
        "Daniel",
        6,
        [
            ("princes", 1, "How many princes did Darius set over the kingdom?", "an hundred and twenty", ["seventy", "twelve", "a thousand"]),
            ("spirit", 3, "What was in Daniel, so that he was preferred above the presidents and princes?", "an excellent spirit", ["great wealth", "a royal name", "a noble family"]),
            ("petition", 7, "For how long was every petition to any God or man forbidden, save to the king?", "thirty days", ["seven days", "forty days", "ten days"]),
            ("law", 8, "According to the law of which peoples could the decree not be changed?", "the Medes and Persians", ["the Babylonians and Chaldeans", "the Assyrians and Egyptians", "the Jews and Samaritans"]),
            ("window", 10, "Toward which city were the windows of Daniel’s chamber open?", "Jerusalem", ["Babylon", "Bethlehem", "Shushan"]),
            ("kneel", 10, "How often did Daniel kneel upon his knees to pray?", "three times a day", ["once a day", "twice a day", "seven times a day"]),
            ("stone", 17, "What was brought and laid upon the mouth of the den?", "a stone", ["a gate", "an iron bar", "a net"]),
            ("night", 18, "How did the king pass the night after Daniel was cast into the den?", "fasting", ["feasting", "sleeping", "judging"]),
            ("angel", 22, "What did Daniel say his God had sent to shut the lions’ mouths?", "his angel", ["his prophet", "a cloud", "his servant Moses"]),
            ("reign", 28, "In the reign of which Persian king, besides Darius, did Daniel prosper?", "Cyrus", ["Nebuchadnezzar", "Belshazzar", "Ahasuerus"]),
        ],
    ),
    (
        "gen-22",
        "Genesis",
        22,
        [
            ("son", 2, "Which son did God tell Abraham to take and offer?", "Isaac", ["Ishmael", "Jacob", "Esau"]),
            ("ass", 3, "What did Abraham saddle early in the morning?", "his ass", ["his camel", "his horse", "his ox"]),
            ("day", 4, "On which day did Abraham lift up his eyes and see the place afar off?", "the third day", ["the first day", "the second day", "the seventh day"]),
            ("fire", 6, "What did Abraham carry in his hand, together with a knife?", "the fire", ["a sling", "a staff", "a bow"]),
            ("lamb", 7, "Isaac saw the fire and the wood, and asked where was what?", "the lamb", ["the ram", "the altar", "the servant"]),
            ("altar", 9, "What did Abraham build at the place which God had told him of?", "an altar", ["a tent", "a house", "a tower"]),
            ("voice", 11, "From where did the angel of the LORD call unto Abraham?", "out of heaven", ["out of a cloud", "out of the thicket", "out of a flame of fire"]),
            ("ram", 13, "What did Abraham see behind him, caught in a thicket by its horns?", "a ram", ["a lamb", "a goat", "a bullock"]),
            ("name", 14, "What name did Abraham give to that place?", "Jehovahjireh", ["Beersheba", "Bethel", "Penuel"]),
            ("seed", 17, "God said he would multiply Abraham’s seed as the sand upon the sea shore, and as what other thing?", "the stars of the heaven", ["the grass of the field", "the drops of the rain", "the trees of the forest"]),
        ],
    ),
    (
        "exo-3",
        "Exodus",
        3,
        [
            ("flock", 1, "Whose flock did Moses keep?", "Jethro", ["Aaron", "Laban", "Pharaoh"]),
            ("mountain", 1, "To which mountain of God did Moses come?", "Horeb", ["Carmel", "Hermon", "Nebo"]),
            ("bush", 2, "In a flame of fire, out of the midst of what did the angel of the LORD appear?", "a bush", ["a rock", "a cave", "a cloud"]),
            ("shoes", 5, "What was Moses told to put off, because the place was holy ground?", "thy shoes", ["thy garment", "thy robe", "thy ring"]),
            ("afraid", 6, "Why did Moses hide his face? He was afraid to do what?", "look upon God", ["speak to Pharaoh", "enter the land", "follow the flock"]),
            ("taskmasters", 7, "The LORD heard the cry of his people in Egypt by reason of whom?", "their taskmasters", ["their elders", "their kings", "their neighbours"]),
            ("land", 8, "The LORD would bring them up unto a good land flowing with what?", "milk and honey", ["wine and oil", "corn and wine", "water and fish"]),
            ("token", 12, "After Moses had brought the people out of Egypt, where would they serve God?", "upon this mountain", ["in the land of Canaan", "in the house of Pharaoh", "beside the sea"]),
            ("name", 14, "When Moses asked for his name, what did God answer?", "I AM THAT I AM", ["The Most High", "The Almighty", "The LORD of hosts"]),
            ("journey", 18, "How far into the wilderness were Moses and the elders to ask leave to go, that they might sacrifice?", "three days’ journey", ["a day’s journey", "seven days’ journey", "forty days’ journey"]),
        ],
    ),
    (
        "1sa-3",
        "1 Samuel",
        3,
        [
            ("minister", 1, "Before whom did the child Samuel minister unto the LORD?", "Eli", ["Elkanah", "Hophni", "Saul"]),
            ("dim", 2, "What began to wax dim, so that Eli could not see?", "his eyes", ["his ears", "his hands", "his memory"]),
            ("lamp", 3, "What had not yet gone out when Samuel was laid down to sleep?", "the lamp of God", ["the fire on the altar", "the light of the morning", "the fire of the sacrifice"]),
            ("called", 4, "Who called Samuel as he lay down to sleep?", "the LORD", ["Eli", "Hophni", "his mother"]),
            ("third", 8, "On which call did Eli perceive that the LORD had called the child?", "the third time", ["the first time", "the second time", "the fourth time"]),
            ("speak", 9, "What did Eli tell Samuel to say, if the LORD called him?", "Speak, LORD; for thy servant heareth", ["Here am I, send me", "Thy will be done", "Lord, I am not worthy"]),
            ("tingle", 11, "What would tingle at the thing the LORD would do in Israel?", "the ears", ["the hands", "the knees", "the hearts"]),
            ("vile", 13, "The LORD would judge Eli’s house because his sons made themselves vile, and he did what?", "restrained them not", ["rebuked them openly", "sent them away", "offered sacrifice for them"]),
            ("doors", 15, "What did Samuel open when he rose in the morning?", "the doors of the house of the LORD", ["the gates of Shiloh", "the windows of the temple", "the veil of the ark"]),
            ("prophet", 20, "All Israel from Dan even to which place knew that Samuel was established to be a prophet?", "Beersheba", ["Hebron", "Bethel", "Gilgal"]),
        ],
    ),
    (
        "1co-13",
        "1 Corinthians",
        13,
        [
            ("cymbal", 1, "Without charity, I am become as sounding brass, or as what?", "a tinkling cymbal", ["a sounding trumpet", "a broken harp", "a silent pipe"]),
            ("mountains", 2, "Having all faith, what could one do?", "remove mountains", ["divide the sea", "raise the dead", "stop the sun"]),
            ("body", 3, "Though I have not charity, I give my body to be what?", "burned", ["stoned", "sold", "scourged"]),
            ("kind", 4, "Charity suffereth long, and is what?", "kind", ["silent", "swift", "wise"]),
            ("thinketh", 5, "Charity is not easily provoked, and thinketh no what?", "evil", ["harm", "wrong", "shame"]),
            ("rejoiceth", 6, "In what doth charity rejoice?", "the truth", ["iniquity", "knowledge", "prophecy"]),
            ("faileth", 8, "Which one never faileth?", "Charity", ["Prophecy", "Tongues", "Knowledge"]),
            ("child", 11, "When I became a man, I put away what?", "childish things", ["my sins", "all knowledge", "my goods"]),
            ("glass", 12, "Now we see through a glass, darkly; but then how?", "face to face", ["eye to eye", "hand to hand", "heart to heart"]),
            ("abideth", 13, "Faith and charity abide with which other?", "hope", ["joy", "peace", "wisdom"]),
        ],
    ),
    (
        "act-12",
        "Acts",
        12,
        [
            ("james", 2, "How did Herod kill James the brother of John?", "the sword", ["stones", "the cross", "a spear"]),
            ("quaternions", 4, "To how many quaternions of soldiers did Herod deliver Peter?", "four", ["two", "seven", "twelve"]),
            ("prayer", 5, "What was made without ceasing of the church unto God for Peter?", "prayer", ["fasting", "sacrifice", "singing"]),
            ("chains", 6, "With what was Peter bound as he slept between two soldiers?", "two chains", ["two ropes", "two cords", "one rope"]),
            ("side", 7, "Where did the angel smite Peter to raise him up?", "on the side", ["on the head", "on the hand", "on the foot"]),
            ("sandals", 8, "What did the angel tell Peter to bind on?", "thy sandals", ["thy helmet", "thy breastplate", "thy crown"]),
            ("gate", 10, "Which gate that leadeth unto the city opened to them of his own accord?", "the iron gate", ["the golden gate", "the sheep gate", "the east gate"]),
            ("house", 12, "At whose house were many gathered together praying?", "Mary", ["Martha", "Rhoda", "Salome"]),
            ("damsel", 13, "What was the name of the damsel who came to hearken at the door of the gate?", "Rhoda", ["Dorcas", "Lydia", "Priscilla"]),
            ("worms", 23, "Of what was Herod eaten when the angel of the Lord smote him?", "worms", ["lions", "fire", "leprosy"]),
        ],
    ),
    (
        "luk-15",
        "Luke",
        15,
        [
            ("sinners", 1, "Who drew near unto him to hear him?", "all the publicans and sinners", ["all the Pharisees and scribes", "all the priests and Levites", "all the disciples"]),
            ("flock", 4, "How many sheep had the man who lost one?", "an hundred", ["ten", "twelve", "a thousand"]),
            ("shoulders", 5, "Upon what did the shepherd lay the sheep when he had found it?", "his shoulders", ["an ass", "a cart", "his arms"]),
            ("silver", 8, "How many pieces of silver had the woman?", "ten", ["twelve", "thirty", "five"]),
            ("living", 13, "In a far country, the younger son wasted his substance in what manner?", "riotous living", ["godly living", "idle living", "careful living"]),
            ("swine", 15, "What was he sent into the fields to feed?", "swine", ["sheep", "oxen", "goats"]),
            ("husks", 16, "What would he fain have filled his belly with?", "the husks", ["the figs", "the corn", "the grapes"]),
            ("ring", 22, "What did the father command to be put on his son’s hand?", "a ring", ["a bracelet", "a glove", "a staff"]),
            ("calf", 23, "What did the father bid his servants bring hither and kill?", "the fatted calf", ["the best lamb", "a young kid", "the fattest ox"]),
            ("musick", 25, "What did the elder son hear as he drew nigh to the house?", "musick and dancing", ["weeping and wailing", "singing and prayer", "shouting and war"]),
        ],
    ),
    (
        "mat-2",
        "Matthew",
        2,
        [
            ("born", 1, "In which town was Jesus born, in the days of Herod the king?", "Bethlehem", ["Nazareth", "Capernaum", "Bethany"]),
            ("star", 2, "What had the wise men seen in the east?", "his star", ["a great light", "a fire", "an angel"]),
            ("troubled", 3, "When Herod heard of the new king, who was troubled with him?", "all Jerusalem", ["all Galilee", "all Egypt", "all Rama"]),
            ("governor", 6, "Out of Bethlehem, said the prophet, shall come a Governor to rule whom?", "my people Israel", ["all the nations", "the princes of Juda", "the wise men"]),
            ("joy", 10, "When they saw the star, how did the wise men rejoice?", "with exceeding great joy", ["with loud singing", "with a great shout", "with tears of gladness"]),
            ("gifts", 11, "What did the wise men present unto the young child?", "gold, and frankincense, and myrrh", ["gold, and silver, and precious stones", "frankincense, and balm, and spices", "silver, and brass, and iron"]),
            ("warned", 12, "How were the wise men warned not to return to Herod?", "in a dream", ["by a prophet", "by an angel", "by a letter"]),
            ("flee", 13, "To which country was Joseph told to flee with the young child and his mother?", "Egypt", ["Syria", "Assyria", "Samaria"]),
            ("age", 16, "Herod slew all the children in Bethlehem of what age and under?", "two years old", ["one year old", "three years old", "twelve years old"]),
            ("city", 23, "He came and dwelt in a city called what?", "Nazareth", ["Capernaum", "Cana", "Bethany"]),
        ],
    ),
]


def build() -> dict:
    verses = parse_kjv_markdown(SOURCE)
    pack = {
        "packId": "who-knows-the-chapter-starter",
        "revision": 2,
        "gameId": "g43-who-knows-the-chapter",
        "engine": "playlist",
        "ruleVersion": 1,
        "translationId": "kjv-pce-source-v1",
        "editionLabel": "King James Bible, Pure Cambridge Edition (supplied source)",
        "rightsStatus": "public-domain",
        "language": "en",
        "offline": True,
        "practiceOnly": True,
        "independentReview": False,
        "openBook": True,
        "reviewedBy": "local-engineering-pack",
        "reviewedAt": "2026-11-28",
        "scoring": {"correct": 100, "incorrect": 0},
        "items": [
            chapter_from_rows(verses, item_id=item_id, book=book, chapter=chapter, rows=rows)
            for item_id, book, chapter, rows in CHAPTERS
        ],
    }
    return finalize(pack)


def main() -> None:
    pack = build()
    OUTPUT.write_text(json.dumps(pack, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"wrote {OUTPUT}")


if __name__ == "__main__":
    main()
