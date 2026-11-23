import 'dart:convert';

import 'finish_the_verse.dart';

/// Remaining local P1 rounds. Detective, friend challenges, live rooms,
/// and family profiles are listed as blocked and are not playable.
const localRoundXp = 100;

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
    summary: 'Find the name across the grid.',
    categoryId: 'words',
  ),
  LocalGameInfo(
    id: 'charades',
    title: 'Bible Charades',
    summary: 'Pass the phone. Act the prompt. No camera and no timer.',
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
    summary: 'Describe the term without the forbidden words. The app does not listen.',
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
    summary: 'Correct a mixed-up name with the verse.',
    categoryId: 'evidence',
  ),
  LocalGameInfo(
    id: 'reviewed-riddle',
    title: 'Reviewed Bible Riddle',
    summary: 'The riddle is in the pack. This device did not write it.',
    categoryId: 'words',
  ),
  LocalGameInfo(
    id: 'yes-no-unknown',
    title: 'Yes, No, or Unknown',
    summary: 'Unknown means the verse does not say. A long chat is not included.',
    categoryId: 'evidence',
  ),
  LocalGameInfo(
    id: 'draw-and-guess',
    title: 'Draw and Guess',
    summary: 'Draw on paper. The app has no canvas and does not save a picture.',
    categoryId: 'people',
  ),
  LocalGameInfo(
    id: 'adaptive-duel',
    title: 'Adaptive Bible Duel',
    summary: 'Practice on this device. There is no other player. A correct answer opens the next level later.',
    categoryId: 'recall',
  ),
  LocalGameInfo(
    id: 'team-relay',
    title: 'Pass and Play Relay',
    summary: 'Three questions on one phone. There is no live room.',
    categoryId: 'groups',
  ),
  LocalGameInfo(
    id: 'bible-detective',
    title: 'Bible Detective',
    summary: 'A draft courtyard. The picture is fictional. The verse is the case.',
    categoryId: 'evidence',
  ),
  LocalGameInfo(
    id: 'escape-the-bible-room',
    title: 'Escape the Bible Room',
    summary: 'An invented archive. The verse, not the lock, is the way out.',
    categoryId: 'evidence',
  ),
  LocalGameInfo(
    id: 'journey-through-the-bible',
    title: 'Journey Through the Bible',
    summary: 'A story path with four stops. It is not a map.',
    categoryId: 'order',
  ),
  LocalGameInfo(
    id: 'character-quest',
    title: 'Character Quest',
    summary: 'Ruth, chapter by chapter. The pictures are not a portrait of a real face.',
    categoryId: 'people',
  ),
  LocalGameInfo(
    id: 'artifact-adventure',
    title: 'Artifact Adventure',
    summary: 'A drawn sling. It is not an archaeological artefact.',
    categoryId: 'evidence',
  ),
  LocalGameInfo(
    id: 'explain-it-simply',
    title: 'Explain It Simply',
    summary: 'Write in your own words. Those words are not graded. The verse check is.',
    categoryId: 'evidence',
  ),
  LocalGameInfo(
    id: 'retell-the-story',
    title: 'Retell the Story',
    summary: 'Type a retelling if you want. Only the event order is scored.',
    categoryId: 'order',
  ),
  LocalGameInfo(
    id: 'bible-analogy',
    title: 'Bible Analogy Challenge',
    summary: 'A made-up modern scene. Pick the reviewed story it was written to match.',
    categoryId: 'evidence',
  ),
  LocalGameInfo(
    id: 'witness-interview',
    title: 'Witness Interview',
    summary: 'A fictional witness. The only answers are the words of the verse.',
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
  });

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
  });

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
      games.add(_game(entry));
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

List<LocalItem> localSessionForSeed(LocalGame game, int seed) {
  final active = game.active;
  if (active.isEmpty) throw StateError('${game.id} has no active items');
  final count = game.roundSize.clamp(1, active.length);
  final start = seed.abs() % active.length;
  return [for (var offset = 0; offset < count; offset++) active[(start + offset) % active.length]];
}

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
  );
}

LocalItem _item(LocalKind kind, Map<String, Object?> json) {
  final options = [
    for (final option in (json['options'] as List<Object?>? ?? const <Object?>[])) option as String,
  ];
  final answer = json['answer'];
  final answerText = answer is List ? (answer).cast<String>().join('\n') : (answer as String? ?? '');
  final storedOptions = answer is List ? answer.cast<String>() : options;
  if (kind == LocalKind.grid) {
    final grid = [for (final row in json['grid'] as List<Object?>) row as String];
    if (grid.isEmpty || grid.any((row) => row.length != grid.first.length)) {
      throw const FormatException('A word search grid must be rectangular');
    }
    if (!grid.join().contains(answerText)) {
      throw FormatException('${json['id']} grid does not contain $answerText');
    }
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
  );
}
