"""Build Bible Connections from the supplied KJV markdown.

Each active board has four groups of four words, hand-made and listed in
BOARD_SPECS below (easiest group first). Every word occurs once on the board
and once, as a whole word, in that group's cited evidence. Evidence is always
copied from the supplied KJV file, never typed. A withdrawn board is stored and
is not dealt; none are kept now.

Spec format, per group: (label, "four words", "Book 1:1", ...cites).
Each board holds at least one deliberate red herring: a word that looks like it
could join a neighbouring group (locusts among the plagues, linen at the burial
and the empty tomb, reed at the mockery and the cross, James, Simon and Judas
among the apostles, Abinadab among Saul's sons, bread among the "I am" sayings,
Ephesus among Paul's cities ...) while only one split of the sixteen words
satisfies all four labels.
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
OUTPUT = ROOT / "apps" / "mobile" / "assets" / "packs" / "bible_connections_v1.json"

BOARD_SPECS = [
 ("connections-names", "Four named sets", 2, [
   ("The four rivers from Eden", "Pison Gihon Hiddekel Euphrates", "Genesis 2:11", "Genesis 2:13", "Genesis 2:14"),
   ("The four faces in Ezekiel", "man lion ox eagle", "Ezekiel 1:10"),
   ("Hebrew captives chosen in Babylon", "Daniel Hananiah Mishael Azariah", "Daniel 1:6"),
   ("The ark-builder and his three sons", "Noah Shem Ham Japheth", "1 Chronicles 1:4"),
 ]),
 ("connections-kings", "Four more named sets", 2, [
   ("The sons of Ham", "Cush Mizraim Put Canaan", "1 Chronicles 1:8"),
   ("The four kings in Genesis 14", "Amraphel Arioch Chedorlaomer Tidal", "Genesis 14:1"),
   ("The sons of Reuben", "Hanoch Pallu Hezron Carmi", "Exodus 6:14"),
   ("Names given in Babylon", "Belteshazzar Shadrach Meshach Abednego", "Daniel 1:7"),
 ]),
 ("connections-egypt-plagues", "Egypt and wise little things", 2, [
   ("Food Israel remembered from Egypt", "cucumbers melons leeks onions", "Numbers 11:5"),
   ("The plagues of Egypt", "frogs lice boil hail", "Exodus 8:2", "Exodus 8:16", "Exodus 9:10", "Exodus 9:18"),
   ("Little creatures that are exceeding wise", "ants conies locusts spider", "Proverbs 30:25", "Proverbs 30:26", "Proverbs 30:27", "Proverbs 30:28"),
   ("Things in Pharaoh's first dream", "kine meadow ears stalk", "Genesis 41:2", "Genesis 41:5"),
 ]),
 ("connections-jacobs-house", "Jacob's house", 2, [
   ("Sons of Jacob by Leah", "Reuben Simeon Judah Zebulun", "Genesis 35:23"),
   ("Sons of Jacob by the handmaids", "Dan Naphtali Gad Asher", "Genesis 35:25", "Genesis 35:26"),
   ("The wives of the patriarchs", "Sarah Rebekah Leah Rachel", "Genesis 49:31", "Genesis 48:7"),
   ("Cities of refuge", "Kedesh Shechem Bezer Golan", "Joshua 20:7", "Joshua 20:8"),
 ]),
 ("connections-reigns", "Kings and judges", 3, [
   ("Early kings of Judah", "Rehoboam Abijam Asa Jehoshaphat", "1 Kings 12:1", "1 Kings 15:1", "1 Kings 15:9", "1 Kings 22:42"),
   ("Kings of northern Israel", "Nadab Elah Zimri Omri", "1 Kings 15:25", "1 Kings 16:8", "1 Kings 16:15", "1 Kings 16:23"),
   ("Judges who delivered or judged Israel", "Othniel Ehud Tola Jair", "Judges 3:9", "Judges 3:15", "Judges 10:1", "Judges 10:3"),
   ("Foreign kings who opposed Israel", "Sihon Og Balak Eglon", "Numbers 21:21", "Numbers 21:33", "Numbers 22:4", "Judges 3:12"),
 ]),
 ("connections-holy-land-places", "Mountains, rivers and cities", 2, [
   ("Mountains", "Nebo Ararat Sinai Gilboa", "Deuteronomy 34:1", "Genesis 8:4", "Exodus 19:20", "1 Samuel 31:1"),
   ("Rivers", "Jabbok Kishon Chebar Arnon", "Genesis 32:22", "1 Kings 18:40", "Ezekiel 1:3", "Deuteronomy 2:24"),
   ("Cities of the Philistines", "Ashdod Gaza Askelon Gath", "1 Samuel 6:17"),
   ("Peoples of Canaan", "Hittites Amorites Perizzites Jebusites", "Exodus 3:8"),
 ]),
]
BOARD_SPECS += [
 ("connections-sacred-things", "Holy things", 3, [
   ("Threads and cloth offered for the tabernacle", "blue purple scarlet linen", "Exodus 25:4"),
   ("Furniture of the tabernacle", "ark table candlestick laver", "Exodus 31:7", "Exodus 31:8", "Exodus 31:9"),
   ("Kept inside the ark of the covenant", "pot manna rod tables", "Hebrews 9:4"),
   ("Stones of the high priest's breastplate", "carbuncle diamond ligure agate", "Exodus 28:17", "Exodus 28:18", "Exodus 28:19"),
 ]),
 ("connections-poetry-lists", "Lists in the poetry", 3, [
   ("Instruments in the last psalm", "trumpet timbrel organs harp", "Psalm 150:3", "Psalm 150:4"),
   ("Things in the shepherd's psalm", "pastures valley oil cup", "Psalm 23:2", "Psalm 23:4", "Psalm 23:5"),
   ("Body parts in the proverb of seven abominations", "tongue hands heart feet", "Proverbs 6:17", "Proverbs 6:18"),
   ("Spices in the garden of the Song", "saffron calamus cinnamon aloes", "Song of Solomon 4:14"),
 ]),
 ("connections-flood-and-babel", "After the flood", 3, [
   ("At the end of the flood", "raven dove olive window", "Genesis 8:6", "Genesis 8:7", "Genesis 8:11"),
   ("Sons of Japheth", "Gomer Magog Madai Javan", "Genesis 10:2"),
   ("Sons of Shem", "Elam Asshur Arphaxad Aram", "Genesis 10:22"),
   ("What the builders of Babel used and raised", "stone slime morter tower", "Genesis 11:3", "Genesis 11:4"),
 ]),
 ("connections-joseph-dreams", "Joseph and the dreamers", 3, [
   ("Joseph's second dream", "sun moon stars eleven", "Genesis 37:9"),
   ("Cargo of the Ishmeelite caravan", "spicery balm myrrh camels", "Genesis 37:25"),
   ("The butler's dream", "branches blossoms clusters grapes", "Genesis 40:10"),
   ("The baker's dream", "white baskets bakemeats birds", "Genesis 40:16", "Genesis 40:17"),
 ]),
 ("connections-davids-circle", "David's circle", 2, [
   ("David's gear against Goliath", "staff stones scrip sling", "1 Samuel 17:40"),
   ("The sons of Jesse", "Eliab Abinadab Shammah David", "1 Samuel 17:13", "1 Samuel 17:14"),
   ("The sons of David", "Amnon Chileab Absalom Adonijah", "2 Samuel 3:2", "2 Samuel 3:3", "2 Samuel 3:4"),
   ("The children of Saul", "Jonathan Merab Michal Melchishua", "1 Samuel 14:49"),
 ]),
 ("connections-elijah-elisha", "Elijah and Elisha", 2, [
   ("Where Elijah went", "Cherith Zarephath Carmel Horeb", "1 Kings 17:3", "1 Kings 17:9", "1 Kings 18:20", "1 Kings 19:8"),
   ("Consumed by fire from the LORD on Carmel", "wood stones dust water", "1 Kings 18:38"),
   ("Elijah's departure", "chariot horses whirlwind mantle", "2 Kings 2:11", "2 Kings 2:13"),
   ("Names in the anointing command at Horeb", "Hazael Jehu Nimshi Shaphat", "1 Kings 19:15", "1 Kings 19:16"),
 ]),
 ("connections-babylon-exile", "Babylon and exile", 3, [
   ("Clothing of the three in the furnace", "coats hosen hats garments", "Daniel 3:21"),
   ("Parts of Nebuchadnezzar's great statue", "gold silver brass clay", "Daniel 2:32", "Daniel 2:33"),
   ("Instruments that signalled worship of the image", "cornet flute sackbut dulcimer", "Daniel 3:5"),
   ("What God promised to the dry bones", "sinews flesh skin breath", "Ezekiel 37:6"),
 ]),
 ("connections-exodus-road", "The road from Egypt", 2, [
   ("Camps on the road out of Egypt", "Etham Pihahiroth Elim Rephidim", "Exodus 13:20", "Exodus 14:2", "Exodus 15:27", "Exodus 17:1"),
   ("Things of the first Passover", "lamb hyssop lintel unleavened", "Exodus 12:5", "Exodus 12:8", "Exodus 12:22"),
   ("Food in the wilderness", "quails dew coriander wafers", "Exodus 16:13", "Exodus 16:31"),
   ("Around the baby Moses", "bulrushes slime pitch flags", "Exodus 2:3"),
 ]),
 ("connections-creatures", "Creatures in the law", 2, [
   ("Made on the fifth and sixth days", "whales fowl cattle beast", "Genesis 1:21", "Genesis 1:24"),
   ("Unclean four-footed beasts", "camel coney hare swine", "Leviticus 11:4", "Leviticus 11:5", "Leviticus 11:6", "Leviticus 11:7"),
   ("Offered in Abram's covenant", "heifer goat ram turtledove", "Genesis 15:9"),
   ("Unclean birds", "ossifrage ospray vulture kite", "Leviticus 11:13", "Leviticus 11:14"),
 ]),
 ("connections-short-books", "Small books and their people", 2, [
   ("Job's friends", "Eliphaz Bildad Zophar Elihu", "Job 2:11", "Job 32:2"),
   ("The family who went to Moab", "Elimelech Naomi Mahlon Chilion", "Ruth 1:2"),
   ("Names in the book of Esther", "Vashti Mordecai Hadassah Haman", "Esther 1:9", "Esther 2:7", "Esther 3:1"),
   ("What God used in Jonah's story", "fish gourd worm wind", "Jonah 2:10", "Jonah 4:7", "Jonah 4:8"),
 ]),
]
BOARD_SPECS += [
 ("connections-solomons-splendour", "Solomon's splendour", 2, [
   ("Solomon's throne", "ivory steps seat lions", "1 Kings 10:18", "1 Kings 10:19"),
   ("Cargo of the ships of Tharshish", "silver apes peacocks Hiram", "1 Kings 10:22"),
   ("Brought by the queen of Sheba", "camels spices gold stones", "1 Kings 10:2"),
   ("Carvings on the temple walls", "cherubims palm flowers figures", "1 Kings 6:29"),
 ]),
 ("connections-women-of-scripture", "Women of Scripture", 2, [
   ("Women in Joshua and Judges", "Rahab Deborah Jael Delilah", "Joshua 2:1", "Judges 4:4", "Judges 4:17", "Judges 16:4"),
   ("Women in 1 Samuel", "Hannah Peninnah Abigail Michal", "1 Samuel 1:4", "1 Samuel 1:20", "1 Samuel 25:3", "1 Samuel 18:20"),
   ("Women in 1 and 2 Kings", "Jezebel Athaliah Huldah Sheba", "1 Kings 16:31", "2 Kings 11:1", "2 Kings 22:14", "1 Kings 10:1"),
   ("Women greeted or praised in the letters", "Phebe Priscilla Lois Eunice", "Romans 16:1", "Romans 16:3", "2 Timothy 1:5"),
 ]),
 ("connections-prophets", "Prophets and prophetesses", 3, [
   ("The major prophets", "Isaiah Jeremiah Ezekiel Daniel", "Isaiah 1:1", "Jeremiah 1:1", "Ezekiel 1:3", "Daniel 1:6"),
   ("Prophetesses", "Miriam Deborah Huldah Anna", "Exodus 15:20", "Judges 4:4", "2 Kings 22:14", "Luke 2:36"),
   ("Prophets in Samuel and Kings", "Nathan Gad Elijah Elisha", "2 Samuel 12:1", "2 Samuel 24:11", "1 Kings 17:1", "1 Kings 19:16"),
   ("Minor prophets", "Micah Nahum Habakkuk Haggai", "Micah 1:1", "Nahum 1:1", "Habakkuk 1:1", "Haggai 1:1"),
 ]),
 ("connections-hebrews-faith", "Hebrews 11", 2, [
   ("Early heroes of faith", "Abel Enoch Noah Abraham", "Hebrews 11:4", "Hebrews 11:5", "Hebrews 11:7", "Hebrews 11:8"),
   ("Deliverers and warriors of faith", "Gedeon Barak Samson Jephthae", "Hebrews 11:32"),
   ("Where the persecuted wandered", "deserts mountains dens caves", "Hebrews 11:38"),
   ("What the faithful suffered", "stoned sawn tempted tormented", "Hebrews 11:37"),
 ]),
 ("connections-matthew-teaching", "Teaching in Matthew", 2, [
   ("Satan's temptations of Jesus", "stones bread pinnacle kingdoms", "Matthew 4:3", "Matthew 4:5", "Matthew 4:8"),
   ("Light images from the Sermon on the Mount", "city bushel candle candlestick", "Matthew 5:14", "Matthew 5:15"),
   ("What Jesus told us to consider about worry", "fowls barns lilies oven", "Matthew 6:26", "Matthew 6:28", "Matthew 6:30"),
   ("What spoils earthly riches", "moth rust thieves treasures", "Matthew 6:19"),
 ]),
 ("connections-spirit-and-flesh", "Spirit and flesh", 2, [
   ("Fruit of the Spirit", "joy longsuffering gentleness temperance", "Galatians 5:22", "Galatians 5:23"),
   ("Items of the armour of God", "breastplate shield helmet sword", "Ephesians 6:14", "Ephesians 6:16", "Ephesians 6:17"),
   ("Blessed in the Sermon on the Mount", "mourn meek merciful peacemakers", "Matthew 5:4", "Matthew 5:5", "Matthew 5:7", "Matthew 5:9"),
   ("Works of the flesh", "witchcraft seditions murders drunkenness", "Galatians 5:20", "Galatians 5:21"),
 ]),
 ("connections-parables", "Parables of Jesus", 2, [
   ("Things in the parable of the lost son", "husks robe ring calf", "Luke 15:16", "Luke 15:22", "Luke 15:23"),
   ("Things in the parable of the good Samaritan", "thieves Levite oil pence", "Luke 10:30", "Luke 10:32", "Luke 10:34", "Luke 10:35"),
   ("Dangers to the sower's seed", "fowls stony scorched choked", "Matthew 13:4", "Matthew 13:5", "Matthew 13:6", "Matthew 13:7"),
   ("Kingdom parables of Matthew 13", "tares leaven treasure pearl", "Matthew 13:25", "Matthew 13:33", "Matthew 13:44", "Matthew 13:46"),
 ]),
 ("connections-signs-of-jesus", "Signs of Jesus", 1, [
   ("The wedding at Cana", "waterpots firkins governor bridegroom", "John 2:6", "John 2:9"),
   ("The feeding of the five thousand", "lad barley loaves fishes", "John 6:9"),
   ("Jesus asleep in the storm", "hinder pillow sea calm", "Mark 4:38", "Mark 4:39"),
   ("The raising of Lazarus", "Bethany stone graveclothes napkin", "John 11:1", "John 11:41", "John 11:44"),
 ]),
 ("connections-passion-week", "From the cross to the garden", 2, [
   ("The soldiers' mockery of Jesus", "robe crown thorns reed", "Matthew 27:28", "Matthew 27:29"),
   ("At the cross", "spunge vinegar vesture spear", "Matthew 27:48", "John 19:24", "John 19:34"),
   ("The burial of Jesus", "myrrh aloes spices linen", "John 19:39", "John 19:40"),
   ("The first Easter morning in John", "stone napkin angels gardener", "John 20:1", "John 20:7", "John 20:12", "John 20:15"),
 ]),
 ("connections-john-gospel", "Words from John's Gospel", 3, [
   ("Names for Jesus in John 1", "Word Lamb Messias Rabbi", "John 1:14", "John 1:29", "John 1:38", "John 1:41"),
   ("Breakfast on the shore", "fire coals fish bread", "John 21:9"),
   ("Jesus's \"I am\" sayings", "light door vine resurrection", "John 9:5", "John 10:9", "John 15:5", "John 11:25"),
   ("Names found only in John", "Nicodemus Nathanael Malchus Didymus", "John 3:1", "John 1:45", "John 18:10", "John 11:16"),
 ]),
 ("connections-apostles-and-family", "The Twelve, the brothers and the betrayal", 3, [
   ("Apostles named in Matthew 10", "Peter Andrew Bartholomew Thomas", "Matthew 10:2", "Matthew 10:3"),
   ("The brothers of Jesus", "James Joses Simon Judas", "Matthew 13:55"),
   ("The betrayal of Jesus", "Gethsemane silver kiss potter", "Matthew 26:36", "Matthew 26:15", "Matthew 26:48", "Matthew 27:7"),
   ("Peter's denial", "cock damsel porch bewrayeth", "Matthew 26:34", "Matthew 26:69", "Matthew 26:71", "Matthew 26:73"),
 ]),
 ("connections-paul-and-the-cities", "Churches and cities", 3, [
   ("Cities where Paul's letters were sent", "Corinth Philippi Colosse Rome", "1 Corinthians 1:2", "Philippians 1:1", "Colossians 1:2", "Romans 1:7"),
   ("Cities of the seven churches of Revelation", "Ephesus Smyrna Pergamos Thyatira", "Revelation 1:11"),
   ("Cities of the first journey", "Antioch Iconium Lystra Derbe", "Acts 13:14", "Acts 13:51", "Acts 14:6"),
   ("Cities of the second journey", "Amphipolis Apollonia Berea Athens", "Acts 17:1", "Acts 17:10", "Acts 17:15"),
 ]),
 ("connections-acts-people", "People in Acts", 2, [
   ("Peoples at Pentecost", "Parthians Medes Elamites Arabians", "Acts 2:9", "Acts 2:11"),
   ("Paul's companions", "Barnabas Silas Timotheus Titus", "Acts 13:2", "Acts 15:40", "Acts 16:1", "Titus 1:4"),
   ("Women in Acts", "Lydia Dorcas Rhoda Sapphira", "Acts 16:14", "Acts 9:36", "Acts 12:13", "Acts 5:1"),
   ("Men chosen to serve tables", "Stephen Prochorus Nicanor Timon", "Acts 6:5"),
 ]),
 ("connections-revelation-visions", "Visions in Revelation", 3, [
   ("Horses of the first four seals", "white red black pale", "Revelation 6:2", "Revelation 6:4", "Revelation 6:5", "Revelation 6:8"),
   ("The four living creatures before the throne", "lion calf man eagle", "Revelation 4:7"),
   ("Signs at the opening of the sixth seal", "sackcloth moon stars figs", "Revelation 6:12", "Revelation 6:13"),
   ("Foundations of the new Jerusalem's wall", "chalcedony sardonyx chrysolite jacinth", "Revelation 21:19", "Revelation 21:20"),
 ]),
 ("connections-nativity", "The Christmas story", 1, [
   ("What the wise men carried", "gold frankincense myrrh treasures", "Matthew 2:11"),
   ("Where the baby was laid", "swaddling manger inn room", "Luke 2:7"),
   ("Places in Matthew's account of the infancy", "Bethlehem Egypt Galilee Nazareth", "Matthew 2:1", "Matthew 2:14", "Matthew 2:22", "Matthew 2:23"),
   ("Faithful ones in Luke's account of the infancy", "Zacharias Elisabeth Simeon Anna", "Luke 1:5", "Luke 2:25", "Luke 2:36"),
 ]),
 ("connections-pauls-lists", "Lists in Paul's letters", 3, [
   ("Gifts of the Spirit in Corinth", "wisdom healing miracles prophecy", "1 Corinthians 12:8", "1 Corinthians 12:9", "1 Corinthians 12:10"),
   ("Hardships Paul lists in Romans", "tribulation distress famine nakedness", "Romans 8:35"),
   ("Paul's beatings and wrecks", "rods stoned shipwreck deep", "2 Corinthians 11:25"),
   ("Paul's perils on the road", "waters robbers heathen wilderness", "2 Corinthians 11:26"),
 ]),
]


def parse_cite(cite: str) -> tuple[str, int, int]:
    book, location = cite.rsplit(" ", 1)
    chapter, verse = location.split(":")
    return book, int(chapter), int(verse)


def passage(verses: dict, book: str, chapter: int, verse: int) -> dict:
    text = verses[(book, chapter, verse)]
    book_id = BOOK_IDS[book]
    return {
        "passageId": f"{book_id}.{chapter}.{verse}",
        "reference": f"{book} {chapter}:{verse}",
        "verseId": f"kjv-pce-source-v1:{book_id}.{chapter}.{verse}",
        "book": book,
        "chapter": chapter,
        "verse": verse,
        "text": text,
    }


def slug(text: str) -> str:
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")


def group(
    verses: dict,
    *,
    group_id: str,
    label: str,
    words: list[str],
    cites: list[tuple[str, int, int]],
) -> dict:
    if len(words) != 4 or len(set(words)) != 4:
        raise SystemExit(f"{group_id} needs four different words")
    lowered_label = label.lower()
    for word in words:
        if re.search(rf"\b{re.escape(word.lower())}\b", lowered_label):
            raise SystemExit(f"{group_id}: label {label!r} contains its own word {word!r}")
    evidence = [passage(verses, book, chapter, verse) for book, chapter, verse in cites]
    combined = "\n".join(entry["text"] for entry in evidence)
    for word in words:
        try:
            unique_span(combined, word)
        except ValueError as error:
            raise SystemExit(f"{group_id}: {error}") from error
    return {"id": group_id, "label": label, "words": words, "evidence": evidence}


def board(
    verses: dict,
    *,
    board_id: str,
    title: str,
    groups: list[dict],
    difficulty: int = 2,
    withdrawn: bool = False,
    withdrawn_reason: str | None = None,
) -> dict:
    if len(groups) != 4:
        raise SystemExit(f"{board_id} needs four groups")
    if difficulty not in (1, 2, 3):
        raise SystemExit(f"{board_id} difficulty must be 1, 2 or 3")
    words = [word for entry in groups for word in entry["words"]]
    folded = [" ".join(word.lower().split()) for word in words]
    if len(folded) != len(set(folded)):
        raise SystemExit(f"{board_id} repeats a word")
    labels = [entry["label"].lower() for entry in groups]
    if len(labels) != len(set(labels)):
        raise SystemExit(f"{board_id} repeats a group label")
    if withdrawn and not withdrawn_reason:
        raise SystemExit(f"{board_id} needs a withdrawn reason")
    return {
        "id": board_id,
        "title": title,
        "difficulty": difficulty,
        "groups": groups,
        "withdrawn": withdrawn,
        "withdrawnReason": withdrawn_reason,
    }


def build_board(verses: dict, spec: tuple) -> dict:
    board_id, title, difficulty, group_specs = spec
    groups = []
    for label, words, *cites in group_specs:
        groups.append(
            group(
                verses,
                group_id=slug(label),
                label=label,
                words=words.split(),
                cites=[parse_cite(cite) for cite in cites],
            )
        )
    return board(verses, board_id=board_id, title=title, groups=groups, difficulty=difficulty)


def check_pack(items: list[dict]) -> None:
    seen_sets: set[frozenset[str]] = set()
    seen_groups: set[frozenset[str]] = set()
    for item in items:
        board_words = frozenset(word for entry in item["groups"] for word in entry["words"])
        if board_words in seen_sets:
            raise SystemExit(f"{item['id']} repeats the word set of another board")
        seen_sets.add(board_words)
        for entry in item["groups"]:
            key = frozenset(entry["words"])
            if key in seen_groups:
                raise SystemExit(f"{item['id']}/{entry['id']} repeats another group")
            seen_groups.add(key)


def build() -> dict:
    verses = parse_kjv_markdown(SOURCE)
    items = [build_board(verses, spec) for spec in BOARD_SPECS]
    ids = [item["id"] for item in items]
    if len(ids) != len(set(ids)):
        raise SystemExit("repeated board id")
    check_pack(items)
    pack = {
        "packId": "bible-connections-starter",
        "revision": 2,
        "gameId": "g18-bible-connections",
        "engine": "grouping",
        "ruleVersion": 1,
        "translationId": "kjv-pce-source-v1",
        "editionLabel": "King James Bible, Pure Cambridge Edition (supplied source)",
        "rightsStatus": "public-domain",
        "language": "en",
        "offline": True,
        "practiceOnly": True,
        "independentReview": False,
        "explicitCategories": True,
        "reviewedBy": "local-engineering-pack",
        "reviewedAt": "2026-11-23",
        "scoring": {"correct": 100, "incorrect": 0},
        "items": items,
    }
    return finalize(pack)


def main() -> None:
    pack = build()
    OUTPUT.write_text(json.dumps(pack, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"wrote {OUTPUT} with {len(pack['items'])} boards")


if __name__ == "__main__":
    main()
