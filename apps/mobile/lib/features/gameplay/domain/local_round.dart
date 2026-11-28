import 'dart:convert';

import 'finish_the_verse.dart';

/// Local rounds. Friend challenges, live rooms, and family profiles are listed
/// as blocked and are not playable here.
const localRoundXp = 100;
const verseRepairGameId = 'verse-repair';

enum LocalKind { choose, order, type, spell, grid, act }

enum LocalPhase { idle, playing, complete }

class LocalGameInfo {
  const LocalGameInfo({
    required this.id,
    required this.title,
    required this.summary,
    required this.categoryId,
  });

  final String id;
  final String title;
  final String summary;
  final String categoryId;
}

const localGames = <LocalGameInfo>[
  LocalGameInfo(
    id: 'true-false',
    title: 'True, False, or Not Stated?',
    summary: 'Judge a claim from one verse. Not stated means that verse does not say it.',
    categoryId: 'evidence',
  ),
  LocalGameInfo(
    id: 'odd-one-out',
    title: 'Bible Odd One Out',
    summary: 'Pick the one name the verse does not contain.',
    categoryId: 'groups',
  ),
  LocalGameInfo(
    id: 'before-after',
    title: 'Before or After?',
    summary: 'Which event does the same book tell first?',
    categoryId: 'order',
  ),
  LocalGameInfo(
    id: 'missing-name',
    title: 'Missing Name',
    summary: 'Fill the name the verse uses.',
    categoryId: 'people',
  ),
  LocalGameInfo(
    id: 'verse-repair',
    title: 'Verse Repair',
    summary: 'Replace the word that is not in the verse.',
    categoryId: 'recall',
  ),
  LocalGameInfo(
    id: 'what-happens-next',
    title: 'What Happens Next?',
    summary: 'Choose what the same book tells later.',
    categoryId: 'order',
  ),
  LocalGameInfo(
    id: 'build-the-timeline',
    title: 'Build the Timeline',
    summary: 'Put events in the order one book tells them.',
    categoryId: 'order',
  ),
  LocalGameInfo(
    id: 'spot-invented',
    title: 'Spot the Invented Detail',
    summary: 'Find the detail that is not in the verse.',
    categoryId: 'evidence',
  ),
  LocalGameInfo(
    id: 'word-guess',
    title: 'Bible Word Guess',
    summary: 'Type the missing word from the line.',
    categoryId: 'words',
  ),
  LocalGameInfo(
    id: 'name-unscrambler',
    title: 'Name Unscrambler',
    summary: 'Tap the letters back into the name.',
    categoryId: 'words',
  ),
  LocalGameInfo(
    id: 'word-search',
    title: 'Bible Word Search',
    summary: 'Find the names in a fresh letter grid. Drag across a word, or tap its first and last letter. A word list works too.',
    categoryId: 'words',
  ),
  LocalGameInfo(
    id: 'charades',
    title: 'Bible Charades',
    summary: 'Act out a Bible person or event in silence while your team guesses. Pass the phone between teams.',
    categoryId: 'people',
  ),
  LocalGameInfo(
    id: 'verse-reference',
    title: 'Verse Reference Challenge',
    summary: 'Match a line to its chapter. The line does not name the book.',
    categoryId: 'recall',
  ),
  LocalGameInfo(
    id: 'bible-crossword',
    title: 'Bible Crossword',
    summary: 'One across answer from a clue. The clue does not contain the answer.',
    categoryId: 'words',
  ),
  LocalGameInfo(
    id: 'passage-jigsaw',
    title: 'Passage Jigsaw',
    summary: 'Put three verses back in the order the book tells them.',
    categoryId: 'order',
  ),
  LocalGameInfo(
    id: 'hidden-bible-names',
    title: 'Hidden Bible Names',
    summary: 'A made-up sentence hides a Bible name across two words. Spaces do not count.',
    categoryId: 'words',
  ),
  LocalGameInfo(
    id: 'bible-taboo',
    title: 'Bible Taboo',
    summary: 'Describe a Bible term without saying the forbidden words. Teams take turns against a timer.',
    categoryId: 'people',
  ),
  LocalGameInfo(
    id: 'theme-trail',
    title: 'Theme Trail',
    summary: 'Find the passage that contains the words. This is not a doctrine.',
    categoryId: 'evidence',
  ),
  LocalGameInfo(
    id: 'treasure-hunt',
    title: 'Bible Treasure Hunt',
    summary: 'Follow a clue to the reference.',
    categoryId: 'evidence',
  ),
  LocalGameInfo(
    id: 'teach-the-scholar',
    title: 'Teach the Confused Scholar',
    summary: 'A study note has a mix-up. Pick the correction the verse supports, and say it in your own words if you like.',
    categoryId: 'evidence',
  ),
  LocalGameInfo(
    id: 'reviewed-riddle',
    title: 'Bible Riddles',
    summary: 'Solve a riddle written by hand for this pack. Ask for up to three hints.',
    categoryId: 'words',
  ),
  LocalGameInfo(
    id: 'yes-no-unknown',
    title: 'Ask Twenty Questions',
    summary: 'Ask a few yes, no, or unknown questions about a hidden person or object, then name it.',
    categoryId: 'evidence',
  ),
  LocalGameInfo(
    id: 'draw-and-guess',
    title: 'Draw and Guess',
    summary: 'Draw a Bible object on the screen while your team guesses. Nothing is saved.',
    categoryId: 'people',
  ),
  LocalGameInfo(
    id: 'adaptive-duel',
    title: 'Adaptive Bible Duel',
    summary: 'Play against a labelled practice bot. Your result sets the level of the next duel.',
    categoryId: 'recall',
  ),
  LocalGameInfo(
    id: 'team-relay',
    title: 'Team Bible Relay',
    summary: 'Teams pass one phone through three linked stages: name the person, find the words, find the evidence.',
    categoryId: 'people',
  ),
  LocalGameInfo(
    id: 'bible-detective',
    title: 'Bible Detective',
    summary: 'Inspect the drawn scene, collect clues, and decide what the verse says. Props that are not in the verse are marked.',
    categoryId: 'evidence',
  ),
  LocalGameInfo(
    id: 'escape-the-bible-room',
    title: 'Escape the Bible Room',
    summary: 'Open locks with invented props and scripture clues to reach the exit. There is no timer.',
    categoryId: 'evidence',
  ),
  LocalGameInfo(
    id: 'journey-through-the-bible',
    title: 'Journey Through the Bible',
    summary: 'Tap the stops on a story route, then put them in the order the book tells them. It is not a map.',
    categoryId: 'order',
  ),
  LocalGameInfo(
    id: 'character-quest',
    title: 'Character Quest',
    summary: 'Follow one person episode by episode and fill a journal from the verses.',
    categoryId: 'people',
  ),
  LocalGameInfo(
    id: 'artifact-adventure',
    title: 'Artifact Adventure',
    summary: 'Inspect an object, connect it to its passage, and unlock a journal entry. Pictures are generic, not archaeology.',
    categoryId: 'evidence',
  ),
  LocalGameInfo(
    id: 'explain-it-simply',
    title: 'Explain It Simply',
    summary: 'Read a short passage, pick its main point, and explain it in your own words if you like.',
    categoryId: 'evidence',
  ),
  LocalGameInfo(
    id: 'retell-the-story',
    title: 'Retell the Story',
    summary: 'Put the events in the order the chapter tells them. A retelling in your own words is optional.',
    categoryId: 'order',
  ),
  LocalGameInfo(
    id: 'bible-analogy',
    title: 'Bible Analogy Challenge',
    summary: 'A made-up modern scene. Pick the story it was written to match.',
    categoryId: 'evidence',
  ),
  LocalGameInfo(
    id: 'witness-interview',
    title: 'Witness Interview',
    summary: 'Question a fictional witness who can only repeat the verses, then decide what happened.',
    categoryId: 'people',
  ),
];

final localGameIds = <String>[for (final game in localGames) game.id];

class LocalEvidence {
  const LocalEvidence({
    required this.reference,
    required this.verseId,
    required this.text,
    this.spanStart,
    this.spanEnd,
  });

  final String reference;
  final String verseId;
  final String text;
  final int? spanStart;
  final int? spanEnd;
}

class LocalItem {
  const LocalItem({
    required this.id,
    required this.prompt,
    required this.options,
    required this.answer,
    required this.aliases,
    required this.grid,
    required this.note,
    required this.evidence,
    required this.withdrawn,
    this.withdrawnReason,
    this.image = '',
    this.caption = '',
    this.reflect = false,
    this.difficulty = 2,
    this.raw = const {},
  });

  /// 1 easy, 2 medium, 3 hard. Packs written before the field existed read as 2.
  final int difficulty;

  /// The item as the pack wrote it. A mechanic reads its own fields from here.
  final Map<String, Object?> raw;
  final String id;
  final String prompt;
  final List<String> options;
  final String answer;
  final List<String> aliases;
  final List<String> grid;
  final String note;
  final List<LocalEvidence> evidence;
  final bool withdrawn;
  final String? withdrawnReason;
  final String image;
  final String caption;
  final bool reflect;
}

class LocalGame {
  const LocalGame({
    required this.id,
    required this.title,
    required this.kind,
    required this.roundSize,
    required this.items,
    this.hidden = false,
    this.hiddenReason,
    this.mechanic = '',
    this.deal,
  });

  /// Names the play loop a pick-one, ordering or act game uses. Empty is the plain loop.
  final String mechanic;

  /// Items in one round when the pack states it. Otherwise [roundSize] clamped to 5 to 10.
  final int? deal;

  /// True when the pack marks the mode as cut. The home screen decides what to do with it.
  final bool hidden;
  final String? hiddenReason;
  final String id;
  final String title;
  final LocalKind kind;
  final int roundSize;
  final List<LocalItem> items;

  List<LocalItem> get active => [for (final item in items) if (!item.withdrawn) item];
}

class LocalRoundPack {
  const LocalRoundPack({
    required this.practiceOnly,
    required this.independentReview,
    required this.rightsStatus,
    required this.blocked,
    required this.games,
  });

  final bool practiceOnly;
  final bool independentReview;
  final String rightsStatus;
  final List<Map<String, String>> blocked;
  final List<LocalGame> games;

  LocalRoundPack merge(LocalRoundPack other) {
    return LocalRoundPack(
      practiceOnly: practiceOnly && other.practiceOnly,
      independentReview: independentReview || other.independentReview,
      rightsStatus: rightsStatus,
      blocked: blocked,
      games: [...games, ...other.games],
    );
  }

  LocalGame? tryGame(String id) {
    for (final game in games) {
      if (game.id == id) return game;
    }
    return null;
  }

  static LocalRoundPack fromJsonString(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Remaining P1 pack root must be an object');
    }
    return LocalRoundPack.fromJson(decoded);
  }

  factory LocalRoundPack.fromJson(Map<String, Object?> json) {
    final scoring = json['scoring'];
    if (scoring is! Map<String, Object?> || scoring['correct'] != 100 || scoring['incorrect'] != 0) {
      throw const FormatException('Remaining P1 scoring must be 100 and 0');
    }
    final games = <LocalGame>[];
    for (final entry in json['games'] as List<Object?>) {
      if (entry is! Map<String, Object?>) throw const FormatException('Each local game must be an object');
      final game = _game(entry);
      games.add(game);
    }
    final blocked = <Map<String, String>>[];
    for (final entry in json['blocked'] as List<Object?>) {
      if (entry is! Map<String, Object?>) continue;
      blocked.add({'id': entry['id'] as String, 'reason': entry['reason'] as String});
    }
    return LocalRoundPack(
      practiceOnly: json['practiceOnly'] as bool,
      independentReview: json['independentReview'] as bool,
      rightsStatus: json['rightsStatus'] as String,
      blocked: blocked,
      games: games,
    );
  }
}

/// Rounds hold 5 to 10 items. A pack with `roundSize` 1 deals 5, or the whole pack if it is smaller.
int localRoundCount(LocalGame game) {
  final wanted = game.deal ?? game.roundSize.clamp(5, 10);
  final active = game.active.length;
  return wanted < active ? wanted : active;
}

/// Each seed starts where the previous round ended, so small packs walk through every item.
List<LocalItem> localSessionForSeed(LocalGame game, int seed) {
  final active = game.active;
  if (active.isEmpty) throw StateError('${game.id} has no active items');
  if (game.mechanic == 'quest') return questEpisodes(active, seed);
  final count = localRoundCount(game);
  final start = (count * (seed.abs() - 1).clamp(0, 1 << 30)) % active.length;
  return [for (var offset = 0; offset < count; offset++) active[(start + offset) % active.length]];
}

/// Character Quest deals one person's episodes in order, and the next person on each seed.
List<LocalItem> questEpisodes(List<LocalItem> items, int seed) {
  String who(LocalItem item) => item.raw['character'] as String? ?? '';
  final people = <String>[];
  for (final item in items) {
    if (!people.contains(who(item))) people.add(who(item));
  }
  final pick = people[(seed.abs() - 1).clamp(0, 1 << 30) % people.length];
  final episodes = [for (final item in items) if (who(item) == pick) item];
  int episode(LocalItem item) => item.raw['episode'] is int ? item.raw['episode'] as int : 0;
  episodes.sort((a, b) => episode(a).compareTo(episode(b)));
  return episodes;
}

/// Crossword clues are one puzzle, so the answers stay hidden until the set is reviewed.
bool revealsAtReview(String gameId) => gameId == 'bible-crossword';

bool localAnswerMatches(LocalKind kind, LocalItem item, {String? selected, List<String>? order, String? typed, String? spelled, String? found}) {
  switch (kind) {
    case LocalKind.choose:
      return selected == item.answer;
    case LocalKind.order:
      if (order == null || order.length != item.options.length) return false;
      for (var index = 0; index < order.length; index++) {
        if (order[index] != item.options[index]) return false;
      }
      return true;
    case LocalKind.type:
      final got = normalizePractice(typed ?? '');
      if (got.isEmpty) return false;
      if (got == normalizePractice(item.answer)) return true;
      return item.aliases.any((alias) => got == normalizePractice(alias));
    case LocalKind.spell:
      return normalizePractice(spelled ?? '') == normalizePractice(item.answer);
    case LocalKind.grid:
      return found == item.answer;
    case LocalKind.act:
      return selected == 'got-it';
  }
}

int xpForLocal({required bool correct}) => correct ? localRoundXp : 0;

String localHomePhase(String? raw) {
  if (raw == null || raw.isEmpty) return 'none';
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) return 'none';
    return switch (decoded['phase']) {
      'review' => 'playing',
      'playing' => 'playing',
      'complete' => 'complete',
      _ => 'none',
    };
  } catch (_) {
    return 'none';
  }
}

LocalGame _game(Map<String, Object?> json) {
  final kind = LocalKind.values.byName(json['kind'] as String);
  final items = <LocalItem>[];
  for (final entry in json['items'] as List<Object?>) {
    if (entry is! Map<String, Object?>) throw const FormatException('A local item must be an object');
    items.add(_item(kind, entry));
  }
  return LocalGame(
    id: json['id'] as String,
    title: json['title'] as String,
    kind: kind,
    roundSize: json['roundSize'] as int,
    items: items,
    hidden: json['hidden'] == true,
    hiddenReason: json['hiddenReason'] as String?,
    mechanic: json['mechanic'] as String? ?? '',
    deal: json['deal'] is int ? json['deal'] as int : null,
  );
}

LocalItem _item(LocalKind kind, Map<String, Object?> json) {
  final options = [
    for (final option in (json['options'] as List<Object?>? ?? const <Object?>[])) option as String,
  ];
  final answer = json['answer'];
  final answerText = answer is List ? (answer).cast<String>().join('\n') : (answer as String? ?? '');
  final storedOptions = answer is List ? answer.cast<String>() : options;
  if (kind == LocalKind.grid && (json['words'] is! List || (json['words'] as List).isEmpty)) {
    throw FormatException('${json['id']} needs a word list for its grid');
  }
  final evidence = <LocalEvidence>[];
  for (final entry in json['evidence'] as List<Object?>) {
    if (entry is! Map<String, Object?>) throw const FormatException('Local evidence must be an object');
    evidence.add(
      LocalEvidence(
        reference: entry['reference'] as String,
        verseId: entry['verseId'] as String,
        text: entry['text'] as String,
        spanStart: entry['spanStart'] is int ? entry['spanStart'] as int : null,
        spanEnd: entry['spanEnd'] is int ? entry['spanEnd'] as int : null,
      ),
    );
  }
  if (evidence.isEmpty) throw const FormatException('A local item needs evidence');
  return LocalItem(
    id: json['id'] as String,
    prompt: json['prompt'] as String? ?? '',
    options: storedOptions,
    answer: answerText,
    aliases: [for (final alias in (json['aliases'] as List<Object?>? ?? const <Object?>[])) alias as String],
    grid: [for (final row in (json['grid'] as List<Object?>? ?? const <Object?>[])) row as String],
    note: json['note'] as String? ?? '',
    evidence: evidence,
    withdrawn: json['withdrawn'] as bool? ?? false,
    withdrawnReason: json['withdrawnReason'] as String?,
    image: json['image'] as String? ?? '',
    caption: json['caption'] as String? ?? '',
    reflect: json['reflect'] == true,
    difficulty: json['difficulty'] is int ? (json['difficulty'] as int).clamp(1, 3) : 2,
    raw: json,
  );
}
