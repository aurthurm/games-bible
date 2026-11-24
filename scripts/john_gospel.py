"""Reviewed Gospel of John items for the four local practice packs.

Quotations are copied from the supplied KJV markdown by the existing builders.
Clues are editorial. A clue must not contain the person's name, an accepted
alias, or any extra hidden name. Evidence claims whose wording is supported
by more than one passage are stored withdrawn and are not dealt.

These counts are the active John set after the starter items already in each
pack: 24 Finish the Verse questions, 12 people, 24 scrambles, and 12 claims.
"""

from __future__ import annotations


def finish_the_verse_items(verses: dict) -> list[dict]:
    from build_g01_pack import blank, item

    def text_of(chapter: int, verse: int) -> str:
        return verses[("John", chapter, verse)]

    def make(
        item_id: str,
        chapter: int,
        verse: int,
        kind: str,
        blanks: list[tuple[str, list[str]]],
        teaching: str,
    ) -> dict:
        text = text_of(chapter, verse)
        built = [
            blank(text, phrase, options)
            for phrase, options in blanks
        ]
        spans = sorted((entry["start"], entry["end"]) for entry in built)
        for index, (start, end) in enumerate(spans):
            if index and start < spans[index - 1][1]:
                raise SystemExit(f"{item_id} blanks overlap")
        return item(
            item_id=item_id,
            book="John",
            chapter=chapter,
            verse=verse,
            kind=kind,
            blanks=built,
            verses=verses,
            teaching=teaching,
        )

    def one(item_id: str, chapter: int, verse: int, phrase: str, options: list[str], teaching: str) -> dict:
        return make(item_id, chapter, verse, "select-one", [(phrase, options)], teaching)

    def many(
        item_id: str,
        chapter: int,
        verse: int,
        first: tuple[str, list[str]],
        second: tuple[str, list[str]],
        teaching: str,
    ) -> dict:
        return make(item_id, chapter, verse, "select-multiple", [first, second], teaching)

    def typed(item_id: str, chapter: int, verse: int, phrase: str, teaching: str) -> dict:
        return make(item_id, chapter, verse, "typed-recall", [(phrase, [])], teaching)

    # Seven of each kind. Together with the three active John starter items
    # (John 3:16 select-one, John 14:6 select-multiple, John 3:16 typed),
    # the pack has 24 active John questions and eight of each kind.
    # John 1:1 stays withdrawn in the starter pack, so it is not dealt here.
    return [
        one(
            "jhn-3-3-again",
            3,
            3,
            "again",
            ["again", "first", "twice", "never"],
            "This verse says a man cannot see the kingdom of God unless he is born again.",
        ),
        one(
            "jhn-8-12-darkness",
            8,
            12,
            "darkness",
            ["darkness", "silence", "prison", "water"],
            "This verse says Jesus is the light of the world, and that whoever follows him shall not walk in darkness.",
        ),
        one(
            "jhn-10-11-sheep",
            10,
            11,
            "sheep",
            ["sheep", "goats", "oxen", "wolves"],
            "This verse says the good shepherd gives his life for the sheep.",
        ),
        one(
            "jhn-11-35-wept",
            11,
            35,
            "wept",
            ["wept", "slept", "sang", "ran"],
            "This verse says that Jesus wept.",
        ),
        one(
            "jhn-14-16-comforter",
            14,
            16,
            "Comforter",
            ["Comforter", "messenger", "prophet", "priest"],
            "This verse says the Father will give another Comforter to abide with the hearers for ever.",
        ),
        one(
            "jhn-19-28-thirst",
            19,
            28,
            "thirst",
            ["thirst", "hunger", "rest", "leave"],
            "This verse says Jesus, knowing all things were accomplished, said that he thirsted.",
        ),
        one(
            "jhn-19-30-finished",
            19,
            30,
            "finished",
            ["finished", "started", "failed", "fled"],
            "This verse says Jesus received the vinegar, said it was finished, and gave up the ghost.",
        ),
        many(
            "jhn-1-29-lamb-sin",
            1,
            29,
            ("Lamb", ["Lamb", "Lion", "King", "Priest"]),
            ("sin", ["sin", "guilt", "debt", "fear"]),
            "This verse says John called Jesus the Lamb of God, which taketh away the sin of the world.",
        ),
        many(
            "jhn-4-14-thirst-well",
            4,
            14,
            ("thirst", ["thirst", "hunger", "sleep", "faint"]),
            ("well", ["well", "river", "cup", "fountain"]),
            "This verse says whoever drinks the water Jesus gives shall never thirst, and that this water shall be in him a well springing up into everlasting life.",
        ),
        many(
            "jhn-6-35-bread-hunger",
            6,
            35,
            ("bread", ["bread", "meat", "fish", "manna"]),
            ("hunger", ["hunger", "fear", "shame", "pain"]),
            "This verse says Jesus is the bread of life, and that the one who comes to him shall never hunger.",
        ),
        many(
            "jhn-8-32-know-free",
            8,
            32,
            ("know", ["know", "forget", "sell", "deny"]),
            ("free", ["free", "rich", "blind", "captive"]),
            "This verse says that knowing the truth shall make the hearers free.",
        ),
        many(
            "jhn-11-25-resurrection-life",
            11,
            25,
            ("resurrection", ["resurrection", "judgment", "temple", "harvest"]),
            ("life", ["life", "light", "peace", "rest"]),
            "This verse says Jesus is the resurrection and the life, and that the one who believes in him shall live even though he were dead.",
        ),
        many(
            "jhn-14-27-peace-afraid",
            14,
            27,
            ("Peace", ["Peace", "Gold", "Silence", "Power"]),
            ("afraid", ["afraid", "angry", "proud", "asleep"]),
            "This verse says Jesus leaves his peace with the hearers and tells them not to let their heart be afraid.",
        ),
        many(
            "jhn-15-5-vine-branches",
            15,
            5,
            ("vine", ["vine", "cedar", "oak", "reed"]),
            ("branches", ["branches", "leaves", "roots", "thorns"]),
            "This verse says Jesus is the vine and the hearers are the branches, and that without him they can do nothing.",
        ),
        typed(
            "jhn-1-14-only-begotten",
            1,
            14,
            "only begotten",
            "This verse says the Word was made flesh and dwelt among us, full of grace and truth.",
        ),
        typed(
            "jhn-3-16-everlasting",
            3,
            16,
            "everlasting life",
            "This verse says whoever believes in the Son should not perish, but have everlasting life.",
        ),
        typed(
            "jhn-8-58-before-abraham",
            8,
            58,
            "Before Abraham was",
            "This verse says Jesus told them that before Abraham was, he is.",
        ),
        typed(
            "jhn-10-30-are-one",
            10,
            30,
            "are one",
            "This verse says Jesus and his Father are one.",
        ),
        typed(
            "jhn-13-34-new-commandment",
            13,
            34,
            "new commandment",
            "This verse gives a new commandment that the hearers love one another as Jesus has loved them.",
        ),
        typed(
            "jhn-15-13-friends",
            15,
            13,
            "for his friends",
            "This verse says the greater love is that a man lay down his life for his friends.",
        ),
        typed(
            "jhn-20-28-my-lord",
            20,
            28,
            "My Lord and my God",
            "This verse says Thomas answered Jesus, My Lord and my God.",
        ),
    ]


def who_am_i_items(verses: dict) -> list[dict]:
    from build_who_am_i_pack import clue, item, leaks

    def person(
        item_id: str,
        identity: str,
        aliases: list[str],
        rejected: list[str],
        disambiguation: str,
        hidden: list[str],
        clues: list[tuple[int, int, str]],
        teaching: str,
    ) -> dict:
        built = item(
            verses,
            item_id=item_id,
            identity=identity,
            aliases=aliases,
            rejected=rejected,
            disambiguation=disambiguation,
            clues=[clue(verses, "John", chapter, verse, text) for chapter, verse, text in clues],
            teaching=teaching,
        )
        blocked = [identity, *aliases, *hidden]
        for entry in built["clues"]:
            if entry["book"] != "John":
                raise SystemExit(f"{item_id} clue is not from John")
            for name in blocked:
                if leaks(entry["text"], name):
                    raise SystemExit(f"{item_id} clue leaks {name!r}: {entry['text']}")
        built["book"] = "John"
        built["hidden"] = hidden
        return built

    return [
        person(
            "who-jhn-nicodemus",
            "Nicodemus",
            [],
            ["Joseph of Arimathaea", "Caiaphas"],
            "Nicodemus, a Pharisee and a ruler of the Jews. He came to Jesus by night and later brought spices for the burial. Not Joseph of Arimathaea.",
            [],
            [
                (3, 1, "He was a man of the Pharisees and a ruler of the Jews."),
                (3, 2, "He came to Jesus by night and said that Jesus was a teacher come from God."),
                (3, 4, "He asked how a man could be born when he is old, and whether he could enter his mother's womb a second time."),
                (7, 51, "He asked whether the law judges a man before it hears him and knows what he does."),
                (19, 39, "He brought a mixture of myrrh and aloes, about a hundred pounds, when Jesus was buried."),
            ],
            "John names Nicodemus, a Pharisee and a ruler of the Jews, who came to Jesus by night and later brought a mixture of myrrh and aloes.",
        ),
        person(
            "who-jhn-woman-of-samaria",
            "The woman of Samaria",
            ["Samaritan woman"],
            ["Mary of Bethany", "Mary Magdalene"],
            "The woman of Samaria who spoke with Jesus at the well. The chapter does not give her a personal name.",
            ["Samaria", "Samaritan"],
            [
                (4, 7, "She came to draw water, and Jesus asked her for a drink."),
                (4, 10, "She was told that if she had known the gift of God and had asked, she would have been given living water."),
                (4, 18, "She was told she had had five husbands, and that the man she now had was not her husband."),
                (4, 19, "She said she perceived that the one speaking to her was a prophet."),
                (4, 29, "She called the city to come see a man who had told her all things she ever did, and she asked if he could be the Christ."),
            ],
            "John tells of a woman of Samaria who came to draw water, was told she had had five husbands, and said to come see a man who told her all things she ever did.",
        ),
        person(
            "who-jhn-man-born-blind",
            "The man born blind",
            [],
            ["Lazarus", "Bartimaeus"],
            "The man born blind in Jerusalem. Jesus sent him to wash in the pool of Siloam. He is not Lazarus.",
            ["born blind"],
            [
                (9, 1, "As Jesus passed by, he saw a man who was blind from birth."),
                (9, 2, "The disciples asked whether this man or his parents had sinned."),
                (9, 6, "Jesus spat on the ground, made clay of the spittle, and anointed the man's eyes."),
                (9, 7, "He was sent to wash in the pool of Siloam, and he came back seeing."),
                (9, 25, "He said he did not know whether the man was a sinner, but that he had been blind and now he could see."),
            ],
            "John tells of the man born blind, who washed in the pool of Siloam and came back seeing, and who said that he had been blind and now could see.",
        ),
        person(
            "who-jhn-lazarus",
            "Lazarus",
            [],
            ["Jesus", "the man born blind"],
            "Lazarus of Bethany, the brother of Mary and Martha, whom Jesus called out of the tomb.",
            [],
            [
                (11, 1, "He was sick in Bethany, the town of Mary and her sister Martha."),
                (11, 3, "His sisters sent word that the one Jesus loved was sick."),
                (11, 14, "Jesus told the disciples plainly that he was dead."),
                (11, 43, "Jesus cried with a loud voice for him to come forth."),
                (11, 44, "He came out bound hand and foot with graveclothes, and Jesus said to loose him and let him go."),
            ],
            "John tells of Lazarus of Bethany, whom Jesus said was dead and then called to come forth, and who came out bound in graveclothes.",
        ),
        person(
            "who-jhn-martha",
            "Martha of Bethany",
            ["Martha"],
            ["Mary of Bethany", "Lazarus", "Mary Magdalene"],
            "Martha of Bethany, sister of Mary and Lazarus. She went out to meet Jesus, confessed him as the Christ, and served at the supper. Not Mary of Bethany.",
            [],
            [
                (11, 20, "When she heard that Jesus was coming, she went and met him, but her sister stayed in the house."),
                (11, 24, "She said she knew her brother would rise again in the resurrection at the last day."),
                (11, 27, "She said she believed that Jesus is the Christ, the Son of God, who should come into the world."),
                (11, 39, "She said that by this time the body would stink, because he had been dead four days."),
                (12, 2, "She served at a supper while her brother sat at the table."),
            ],
            "John tells of Martha of Bethany, who went to meet Jesus, said she believed he is the Christ, the Son of God, and served at the supper.",
        ),
        person(
            "who-jhn-mary-bethany",
            "Mary of Bethany",
            ["Mary the sister of Martha"],
            ["Mary", "Mary Magdalene", "Mary the mother of Jesus", "Martha of Bethany"],
            "Mary of Bethany, sister of Martha and Lazarus, who anointed Jesus' feet and wiped them with her hair. The name Mary alone is not enough. Not Mary Magdalene, and not Mary the mother of Jesus.",
            ["Mary"],
            [
                (11, 2, "She had anointed the Lord with ointment and wiped his feet with her hair, and her brother was sick."),
                (11, 32, "When she reached Jesus she fell at his feet and said that if he had been there her brother would not have died."),
                (12, 3, "She took a pound of very costly ointment of spikenard, anointed Jesus' feet, and wiped them with her hair, and the house was filled with the odour."),
                (12, 7, "Jesus said to let her alone, because she had kept this for the day of his burying."),
                (11, 31, "The people comforting her in the house followed when she rose hastily, thinking she was going to the grave to weep."),
            ],
            "John tells of Mary of Bethany, who anointed Jesus' feet with ointment and wiped them with her hair, which Jesus said she had kept for the day of his burying.",
        ),
        person(
            "who-jhn-thomas",
            "Thomas",
            ["Didymus"],
            ["Peter", "Nathanael"],
            "Thomas, also called Didymus. He was absent when Jesus first came to the disciples, and then said, My Lord and my God.",
            [],
            [
                (11, 16, "He told the other disciples that they should go too, so they might die with Jesus."),
                (14, 5, "He said they did not know where Jesus was going, and asked how they could know the way."),
                (20, 24, "He was one of the twelve, and he was not with the others when Jesus came."),
                (20, 25, "He said that unless he saw the print of the nails and put his hand into the side, he would not believe."),
                (20, 28, "He answered, My Lord and my God."),
            ],
            "John tells of Thomas, called Didymus, who was absent when Jesus came, said he would not believe unless he saw the print of the nails, and then answered, My Lord and my God.",
        ),
        person(
            "who-jhn-nathanael",
            "Nathanael",
            [],
            ["Philip", "Andrew", "Bartholomew"],
            "Nathanael of Cana in Galilee. Jesus saw him under the fig tree and called him an Israelite indeed. John does not call him Bartholomew, so that name is not accepted here.",
            [],
            [
                (1, 46, "He asked whether any good thing could come out of Nazareth."),
                (1, 47, "Jesus called him an Israelite indeed, in whom is no guile."),
                (1, 48, "Before Philip called him, he was under a fig tree, and Jesus had seen him there."),
                (1, 49, "He said, Rabbi, thou art the Son of God; thou art the King of Israel."),
                (21, 2, "He was of Cana in Galilee and was together with the other disciples."),
            ],
            "John tells of Nathanael of Cana in Galilee, whom Jesus saw under the fig tree and called an Israelite indeed, in whom is no guile.",
        ),
        person(
            "who-jhn-judas",
            "Judas Iscariot",
            [],
            ["Judas", "Judas not Iscariot", "Jude", "Peter"],
            "Judas Iscariot, one of the twelve, who kept the bag and betrayed Jesus. Bare Judas is not enough, because John 14:22 names another Judas.",
            ["Judas", "Iscariot"],
            [
                (6, 71, "He was one of the twelve, and he was the one who would betray Jesus."),
                (12, 6, "He said what he said not because he cared for the poor, but because he was a thief and had the bag."),
                (13, 26, "Jesus dipped a sop and gave it to him."),
                (13, 27, "After the sop, Satan entered into him, and Jesus told him to do quickly what he was going to do."),
                (18, 3, "He came with a band of men and officers, carrying lanterns, torches, and weapons."),
            ],
            "John tells of Judas Iscariot, one of the twelve, who would betray Jesus, had the bag, and came with lanterns, torches, and weapons.",
        ),
        person(
            "who-jhn-pilate",
            "Pontius Pilate",
            ["Pilate"],
            ["Caiaphas", "the chief priests"],
            "Pontius Pilate, the governor who questioned Jesus and wrote the title on the cross. The Gospel of John calls him Pilate.",
            [],
            [
                (18, 33, "He called Jesus into the judgment hall and asked whether he was the King of the Jews."),
                (18, 38, "He asked, What is truth? and then told the crowd he found no fault in Jesus."),
                (19, 15, "He asked whether he should crucify their king."),
                (19, 19, "He wrote a title and put it on the cross: Jesus of Nazareth the King of the Jews."),
                (19, 22, "He refused to change that title, and said that what he had written, he had written."),
            ],
            "John tells of Pilate, who asked Jesus if he was the King of the Jews, said he found no fault in him, and wrote the title on the cross.",
        ),
        person(
            "who-jhn-baptist",
            "John the Baptist",
            [],
            ["John", "John the apostle", "the disciple whom Jesus loved"],
            "John the Baptist, sent to bear witness of the Light. He said he was not the Christ and called Jesus the Lamb of God. The name John alone is not enough, and he is not the apostle.",
            ["John", "Baptist"],
            [
                (1, 7, "He came for a witness, to bear witness of the Light, so that all might believe through him."),
                (1, 8, "He was not that Light, but was sent to bear witness of that Light."),
                (1, 20, "He confessed, and did not deny it: he was not the Christ."),
                (1, 23, "He said he was the voice of one crying in the wilderness, Make straight the way of the Lord, as the prophet Esaias had said."),
                (1, 29, "He saw Jesus coming and said, Behold the Lamb of God, which taketh away the sin of the world."),
            ],
            "These verses say John the Baptist came to bear witness of the Light, confessed he was not the Christ, and called Jesus the Lamb of God.",
        ),
        person(
            "who-jhn-mary-magdalene",
            "Mary Magdalene",
            ["Magdalene"],
            ["Mary", "Mary of Bethany", "Mary the mother of Jesus"],
            "Mary Magdalene, who came to the sepulchre while it was still dark and then told the disciples she had seen the Lord. The name Mary alone is not enough. Not Mary of Bethany, and not Mary the mother of Jesus.",
            ["Mary"],
            [
                (20, 1, "Early on the first day of the week, while it was still dark, she came to the sepulchre and saw that the stone had been taken away."),
                (20, 11, "She stood outside the sepulchre weeping and stooped to look inside."),
                (20, 13, "She said they had taken away her Lord, and she did not know where they had laid him."),
                (20, 15, "She supposed the one speaking to her was the gardener and asked where the body had been laid."),
                (20, 18, "She came and told the disciples that she had seen the Lord."),
            ],
            "John tells of Mary Magdalene, who came to the sepulchre while it was still dark, stood there weeping, and then told the disciples she had seen the Lord.",
        ),
    ]


def verse_scramble_items(verses: dict) -> list[dict]:
    from build_verse_scramble_pack import item

    # John 11:35 and John 14:6 are already in the starter pack.
    specs = [
        (1, 1, "This verse says that in the beginning the Word was with God, and the Word was God."),
        (1, 14, "This verse says the Word was made flesh and dwelt among us, full of grace and truth."),
        (1, 29, "This verse says John called Jesus the Lamb of God, which taketh away the sin of the world."),
        (3, 3, "This verse says a man cannot see the kingdom of God unless he is born again."),
        (3, 16, "This verse says God loved the world and gave his only begotten Son so that believers would have everlasting life."),
        (3, 17, "This verse says God sent his Son not to condemn the world, but that the world through him might be saved."),
        (4, 14, "This verse says whoever drinks the water Jesus gives shall never thirst, and that this water shall be in him a well springing up into everlasting life."),
        (6, 35, "This verse says Jesus is the bread of life, and that the one who comes to him shall never hunger."),
        (8, 12, "This verse says Jesus is the light of the world, and that whoever follows him shall have the light of life."),
        (8, 32, "This verse says that knowing the truth shall make the hearers free."),
        (8, 58, "This verse says Jesus told them that before Abraham was, he is."),
        (10, 11, "This verse says the good shepherd gives his life for the sheep."),
        (11, 25, "This verse says Jesus is the resurrection and the life, and that the one who believes in him shall live even though he were dead."),
        (13, 34, "This verse gives a new commandment that the hearers love one another as Jesus has loved them."),
        (14, 27, "This verse says Jesus leaves his peace with the hearers and tells them not to let their heart be afraid."),
        (15, 5, "This verse says Jesus is the vine and the hearers are the branches, and that without him they can do nothing."),
        (15, 13, "This verse says the greater love is that a man lay down his life for his friends."),
        (16, 33, "This verse says the hearers shall have tribulation in the world, and the speaker tells them to be of good cheer: he has overcome the world."),
        (17, 3, "This verse says eternal life is knowing the only true God, and Jesus Christ, whom he sent."),
        (19, 30, "This verse says Jesus received the vinegar, said it was finished, and gave up the ghost."),
        (20, 28, "This verse says Thomas answered Jesus, My Lord and my God."),
        (20, 31, "This verse says these things are written so the readers might believe that Jesus is the Christ, the Son of God, and have life through his name."),
    ]
    return [
        item(
            verses,
            item_id=f"scramble-jhn-{chapter}-{verse}",
            book="John",
            chapter=chapter,
            verse=verse,
            teaching=teaching,
        )
        for chapter, verse, teaching in specs
    ]


def find_the_evidence_items(verses: dict) -> list[dict]:
    from build_find_evidence_pack import item

    def claim(
        item_id: str,
        text: str,
        correct: tuple[str, int, int, str],
        distractors: list[tuple[str, int, int]],
        withdrawn: bool = False,
        withdrawn_reason: str | None = None,
        teaching: str | None = None,
    ) -> dict:
        built = item(
            verses,
            item_id=item_id,
            claim=text,
            correct=correct,
            distractors=distractors,
            withdrawn=withdrawn,
            withdrawn_reason=withdrawn_reason,
            teaching=teaching,
        )
        built["book"] = "John"
        return built

    return [
        claim(
            "evidence-jhn-word-was-god",
            "The Word was God.",
            ("John", 1, 1, "the Word was God"),
            [("John", 1, 14), ("John", 3, 16)],
            teaching="The supporting verse says the Word was with God, and the Word was God.",
        ),
        claim(
            "evidence-jhn-born-again",
            "A man must be born again to see the kingdom of God.",
            ("John", 3, 3, "Except a man be born again"),
            [("John", 3, 5), ("John", 3, 16)],
            teaching="The supporting verse says that except a man be born again, he cannot see the kingdom of God.",
        ),
        claim(
            "evidence-jhn-god-so-loved",
            "God so loved the world that he gave his only begotten Son.",
            ("John", 3, 16, "God so loved the world"),
            [("John", 3, 17), ("John", 1, 1)],
            teaching="The supporting verse says God so loved the world that he gave his only begotten Son.",
        ),
        claim(
            "evidence-jhn-five-husbands",
            "A woman was told that she had had five husbands.",
            ("John", 4, 18, "thou hast had five husbands"),
            [("John", 4, 17), ("John", 4, 7)],
            teaching="The supporting verse says she was told she had had five husbands.",
        ),
        claim(
            "evidence-jhn-never-hunger",
            "Jesus said that whoever comes to him shall never hunger.",
            ("John", 6, 35, "shall never hunger"),
            [("John", 6, 48), ("John", 4, 14)],
            teaching="The supporting verse says that he who comes to Jesus shall never hunger.",
        ),
        claim(
            "evidence-jhn-spat-clay",
            "Jesus spat on the ground and made clay of the spittle.",
            ("John", 9, 6, "he spat on the ground, and made clay of the spittle"),
            [("John", 9, 1), ("John", 9, 7)],
            teaching="The supporting verse says he spat on the ground and made clay of the spittle.",
        ),
        claim(
            "evidence-jhn-jesus-wept",
            "Jesus wept.",
            ("John", 11, 35, "Jesus wept."),
            [("John", 11, 25), ("John", 11, 43)],
            teaching="The supporting verse says that Jesus wept.",
        ),
        claim(
            "evidence-jhn-resurrection",
            "Jesus said that he is the resurrection and the life.",
            ("John", 11, 25, "I am the resurrection, and the life"),
            [("John", 11, 24), ("John", 11, 35)],
            teaching="The supporting verse says Jesus told her, I am the resurrection, and the life.",
        ),
        claim(
            "evidence-jhn-new-commandment",
            "Jesus gave a new commandment to love one another.",
            ("John", 13, 34, "A new commandment I give unto you"),
            [("John", 15, 12), ("John", 13, 35)],
            teaching="The supporting verse says Jesus gave a new commandment, that they love one another as he had loved them.",
        ),
        claim(
            "evidence-jhn-way-truth-life",
            "Jesus said that he is the way, the truth, and the life.",
            ("John", 14, 6, "I am the way, the truth, and the life"),
            [("John", 14, 2), ("John", 11, 25)],
            teaching="The supporting verse says Jesus said he is the way, the truth, and the life.",
        ),
        claim(
            "evidence-jhn-it-is-finished",
            "Jesus said, It is finished.",
            ("John", 19, 30, "It is finished"),
            [("John", 19, 28), ("John", 17, 4)],
            teaching="The supporting verse says that after Jesus received the vinegar, he said, It is finished.",
        ),
        claim(
            "evidence-jhn-my-lord",
            "Thomas said, My Lord and my God.",
            ("John", 20, 28, "My Lord and my God"),
            [("John", 20, 16), ("John", 20, 13)],
            teaching="The supporting verse says Thomas answered, My Lord and my God.",
        ),
        claim(
            "evidence-jhn-cana-wine",
            "Jesus made water into wine at Cana.",
            ("John", 2, 9, "the water that was made wine"),
            [("John", 4, 46), ("John", 11, 35)],
            withdrawn=True,
            withdrawn_reason=(
                "Withdrawn before publication. John 2:9 says the water was made wine "
                "at the wedding in Cana, and John 4:46 says Jesus made the water wine "
                "at Cana of Galilee. More than one passage supports this claim, so it is not dealt."
            ),
        ),
    ]
