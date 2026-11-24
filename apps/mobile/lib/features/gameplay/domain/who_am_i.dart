import 'dart:convert';

import '../../home/book_choice.dart';
import 'finish_the_verse.dart';
import 'pack_note.dart';

/// Who Am I? practice scoring.
///
/// A correct name on the first clue is 100 XP. Each later clue lowers that
/// to 80, 60, 40, then 20. A miss is 0. Three wrong names end the person.
/// Asking for the next clue is not a wrong guess. Names use the same
/// practice normalisation as typed verses: case and punctuation do not matter.
const whoAmIMaxGuesses = 3;
const whoAmIRoundSize = 3;
const whoAmIXpByCluesRevealed = [100, 80, 60, 40, 20];
const whoAmIGameId = 'who-am-i';

class WhoClue {
  const WhoClue({
    required this.text,
    required this.reference,
    required this.verseId,
    required this.evidence,
    this.book,
  });

  final String text;
  final String reference;
  final String verseId;
  final String evidence;
  final String? book;
}

class WhoQuestion {
  const WhoQuestion({
    required this.id,
    required this.identity,
    required this.aliases,
    required this.rejected,
    required this.disambiguation,
    required this.clues,
    required this.withdrawn,
    this.withdrawnReason,
    this.book,
    this.teaching,
  });

  final String id;
  final String identity;
  final List<String> aliases;
  final List<String> rejected;
  final String disambiguation;
  final List<WhoClue> clues;
  final bool withdrawn;
  final String? withdrawnReason;
  final String? book;
  final String? teaching;

  List<String> get acceptedNames => [identity, ...aliases];
}

class WhoAmIPack {
  const WhoAmIPack({
    required this.packId,
    required this.editionLabel,
    required this.rightsStatus,
    required this.practiceOnly,
    required this.independentReview,
    required this.portraits,
    required this.xpByCluesRevealed,
    required this.maxGuesses,
    required this.items,
  });

  final String packId;
  final String editionLabel;
  final String rightsStatus;
  final bool practiceOnly;
  final bool independentReview;
  final bool portraits;
  final List<int> xpByCluesRevealed;
  final int maxGuesses;
  final List<WhoQuestion> items;

  WhoQuestion? tryById(String id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  static WhoAmIPack fromJsonString(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Who Am I? pack root must be an object');
    }
    return WhoAmIPack.fromJson(decoded);
  }

  factory WhoAmIPack.fromJson(Map<String, Object?> json) {
    final scoring = json['scoring'];
    if (scoring is! Map<String, Object?>) {
      throw const FormatException('scoring must be an object');
    }
    final xp = [
      for (final value in scoring['byCluesRevealed'] as List<Object?>) value as int,
    ];
    if (xp.length != 5 || xp.any((value) => value < 0)) {
      throw const FormatException('Who Am I? scoring needs five non-negative values');
    }
    final seen = <String>{};
    final items = <WhoQuestion>[];
    for (final entry in json['items'] as List<Object?>) {
      if (entry is! Map<String, Object?>) {
        throw const FormatException('Each identity must be an object');
      }
      final question = _question(entry);
      if (!seen.add(question.id)) {
        throw FormatException('Duplicate identity ${question.id}');
      }
      items.add(question);
    }
    return WhoAmIPack(
      packId: json['packId'] as String,
      editionLabel: json['editionLabel'] as String,
      rightsStatus: json['rightsStatus'] as String,
      practiceOnly: json['practiceOnly'] as bool,
      independentReview: json['independentReview'] as bool,
      portraits: json['portraits'] as bool,
      xpByCluesRevealed: xp,
      maxGuesses: scoring['maxGuesses'] as int,
      items: items,
    );
  }
}

int xpForWhoAmI({required bool correct, required int cluesRevealed}) {
  if (!correct) return 0;
  if (cluesRevealed < 1 || cluesRevealed > whoAmIXpByCluesRevealed.length) {
    throw ArgumentError('Clue count $cluesRevealed is outside the scoring table');
  }
  final xp = whoAmIXpByCluesRevealed[cluesRevealed - 1];
  if (xp < 0) throw ArgumentError('XP cannot be negative');
  return xp;
}

enum WhoHome { none, playing, complete }

WhoHome whoHomeFrom(String? raw) {
  if (raw == null || raw.isEmpty) return WhoHome.none;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) return WhoHome.none;
    return switch (decoded['phase']) {
      'playing' => WhoHome.playing,
      'complete' => WhoHome.complete,
      _ => WhoHome.none,
    };
  } catch (_) {
    return WhoHome.none;
  }
}

bool nameMatches(WhoQuestion question, String guess) {
  final got = normalizePractice(guess);
  if (got.isEmpty) return false;
  return question.acceptedNames.map(normalizePractice).contains(got);
}

List<WhoQuestion> whoSessionForSeed(WhoAmIPack pack, int seed, {String? book}) {
  final active = [
    for (final item in pack.items)
      if (!item.withdrawn && inChosenBook(item.book, book)) item,
  ];
  if (active.length < whoAmIRoundSize) {
    throw StateError('Who Am I? needs at least $whoAmIRoundSize active people');
  }
  final start = seed.abs() % active.length;
  return [
    for (var offset = 0; offset < whoAmIRoundSize; offset++)
      active[(start + offset) % active.length],
  ];
}

WhoQuestion _question(Map<String, Object?> json) {
  final identity = json['identity'] as String;
  final aliases = [for (final name in json['aliases'] as List<Object?>) name as String];
  final cluesJson = json['clues'] as List<Object?>;
  final clues = <WhoClue>[];
  for (final entry in cluesJson) {
    if (entry is! Map<String, Object?>) {
      throw const FormatException('A clue must be an object');
    }
    final text = entry['text'] as String;
    final evidence = entry['evidence'] as String;
    if (text.trim().isEmpty || evidence.trim().isEmpty) {
      throw const FormatException('A clue needs text and a verse');
    }
    for (final name in [identity, ...aliases]) {
      if (_containsName(text, name)) {
        throw FormatException('Clue leaks "$name"');
      }
    }
    clues.add(
      WhoClue(
        text: text,
        reference: entry['reference'] as String,
        verseId: entry['verseId'] as String,
        evidence: evidence,
        book: readPackBook(entry),
      ),
    );
  }
  if (clues.length != 5) {
    throw FormatException('$identity needs five clues');
  }
  final withdrawn = json['withdrawn'] as bool;
  final reason = json['withdrawnReason'] as String?;
  if (withdrawn && (reason == null || reason.isEmpty)) {
    throw const FormatException('A withdrawn identity needs a reason');
  }
  return WhoQuestion(
    id: json['id'] as String,
    identity: identity,
    aliases: aliases,
    rejected: [for (final name in json['rejected'] as List<Object?>) name as String],
    disambiguation: json['disambiguation'] as String,
    clues: clues,
    withdrawn: withdrawn,
    withdrawnReason: reason,
    book: readPackBook(json) ?? (clues.isEmpty ? null : clues.first.book),
    teaching: readPackTeaching(json),
  );
}

bool _containsName(String text, String name) {
  return RegExp('\\b${RegExp.escape(name)}\\b', caseSensitive: false).hasMatch(text);
}
