import 'dart:convert';
import 'dart:math';

import '../../home/book_choice.dart';
import 'pack_note.dart';

/// Verse Scramble practice scoring.
///
/// Tiles keep the source case and punctuation. Repeated words are separate
/// tiles. A solution is correct when the tile texts, in order, equal the
/// source tiles. Identical words may swap with each other. "And" is not
/// "and", and "light:" is not "light." A correct board is 100 practice XP,
/// 60 after the one hint, and 0 when the order is wrong.
const scrambleXpCorrect = 100;
const scrambleXpHinted = 60;
const scrambleRoundSize = 3;
const verseScrambleGameId = 'verse-scramble';

enum ScrambleHome { none, playing, complete }

class ScrambleToken {
  const ScrambleToken({required this.id, required this.text});

  final String id;
  final String text;
}

class ScrambleVerse {
  const ScrambleVerse({
    required this.id,
    required this.reference,
    required this.verseId,
    required this.text,
    required this.tileKind,
    required this.tokens,
    required this.withdrawn,
    this.withdrawnReason,
    this.book,
    this.teaching,
  });

  final String id;
  final String reference;
  final String verseId;
  final String text;
  final String tileKind;
  final List<ScrambleToken> tokens;
  final bool withdrawn;
  final String? withdrawnReason;
  final String? book;
  final String? teaching;
}

class VerseScramblePack {
  const VerseScramblePack({
    required this.packId,
    required this.editionLabel,
    required this.rightsStatus,
    required this.practiceOnly,
    required this.independentReview,
    required this.xpCorrect,
    required this.xpHinted,
    required this.items,
  });

  final String packId;
  final String editionLabel;
  final String rightsStatus;
  final bool practiceOnly;
  final bool independentReview;
  final int xpCorrect;
  final int xpHinted;
  final List<ScrambleVerse> items;

  ScrambleVerse? tryById(String id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  static VerseScramblePack fromJsonString(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Verse Scramble pack root must be an object');
    }
    return VerseScramblePack.fromJson(decoded);
  }

  factory VerseScramblePack.fromJson(Map<String, Object?> json) {
    final scoring = json['scoring'];
    if (scoring is! Map<String, Object?>) {
      throw const FormatException('scoring must be an object');
    }
    final seen = <String>{};
    final items = <ScrambleVerse>[];
    for (final entry in json['items'] as List<Object?>) {
      if (entry is! Map<String, Object?>) {
        throw const FormatException('Each scramble must be an object');
      }
      final verse = _verse(entry);
      if (!seen.add(verse.id)) throw FormatException('Duplicate scramble ${verse.id}');
      items.add(verse);
    }
    final correct = scoring['correct'] as int;
    final hinted = scoring['correctWithHint'] as int;
    if (correct < 0 || hinted < 0 || scoring['incorrect'] != 0) {
      throw const FormatException('Scramble scoring must not award negative XP');
    }
    return VerseScramblePack(
      packId: json['packId'] as String,
      editionLabel: json['editionLabel'] as String,
      rightsStatus: json['rightsStatus'] as String,
      practiceOnly: json['practiceOnly'] as bool,
      independentReview: json['independentReview'] as bool,
      xpCorrect: correct,
      xpHinted: hinted,
      items: items,
    );
  }
}

int xpForScramble({required bool correct, required bool hintUsed}) {
  if (!correct) return 0;
  return hintUsed ? scrambleXpHinted : scrambleXpCorrect;
}

bool orderMatches(ScrambleVerse verse, List<String> placedIds) {
  if (placedIds.length != verse.tokens.length) return false;
  final byId = {for (final token in verse.tokens) token.id: token};
  for (var index = 0; index < verse.tokens.length; index++) {
    final placed = byId[placedIds[index]];
    if (placed == null || placed.text != verse.tokens[index].text) return false;
  }
  return true;
}

List<String> scrambledIds(ScrambleVerse verse, int seed) {
  final ids = [for (final token in verse.tokens) token.id];
  final random = Random(_mix(seed, verse.id));
  for (var index = ids.length - 1; index > 0; index--) {
    final swap = random.nextInt(index + 1);
    final current = ids[index];
    ids[index] = ids[swap];
    ids[swap] = current;
  }
  final original = [for (final token in verse.tokens) token.id];
  if (_sameIds(ids, original) && ids.length > 1) {
    final first = ids[0];
    ids[0] = ids[1];
    ids[1] = first;
  }
  return ids;
}

List<String> hintedPlacement({
  required ScrambleVerse verse,
  required List<String> answerIds,
}) {
  final byId = {for (final token in verse.tokens) token.id: token};
  var target = answerIds.length;
  for (var index = 0; index < answerIds.length; index++) {
    final placed = byId[answerIds[index]];
    if (placed == null || placed.text != verse.tokens[index].text) {
      target = index;
      break;
    }
  }
  if (target >= verse.tokens.length) return [...answerIds];
  final correctId = verse.tokens[target].id;
  final next = [for (final id in answerIds) if (id != correctId) id];
  if (target >= next.length) {
    next.add(correctId);
  } else {
    next.insert(target, correctId);
  }
  return next;
}

List<ScrambleVerse> scrambleSessionForSeed(VerseScramblePack pack, int seed, {String? book}) {
  final active = [
    for (final item in pack.items)
      if (!item.withdrawn && inChosenBook(item.book, book)) item,
  ];
  if (active.length < scrambleRoundSize) {
    throw StateError('Verse Scramble needs at least $scrambleRoundSize active verses');
  }
  final start = seed.abs() % active.length;
  return [
    for (var offset = 0; offset < scrambleRoundSize; offset++)
      active[(start + offset) % active.length],
  ];
}

ScrambleHome scrambleHomeFrom(String? raw) {
  if (raw == null || raw.isEmpty) return ScrambleHome.none;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) return ScrambleHome.none;
    return switch (decoded['phase']) {
      'playing' => ScrambleHome.playing,
      'complete' => ScrambleHome.complete,
      _ => ScrambleHome.none,
    };
  } catch (_) {
    return ScrambleHome.none;
  }
}

ScrambleVerse _verse(Map<String, Object?> json) {
  final text = json['text'] as String;
  final tokens = <ScrambleToken>[];
  final seen = <String>{};
  for (final entry in json['tokens'] as List<Object?>) {
    if (entry is! Map<String, Object?>) {
      throw const FormatException('A tile must be an object');
    }
    final token = ScrambleToken(id: entry['id'] as String, text: entry['text'] as String);
    if (token.text.isEmpty || !seen.add(token.id)) {
      throw FormatException('Bad tile ${token.id}');
    }
    tokens.add(token);
  }
  if (tokens.isEmpty || tokens.map((token) => token.text).join(' ') != text) {
    throw FormatException('Tiles do not rebuild ${json['reference']}');
  }
  final withdrawn = json['withdrawn'] as bool;
  final reason = json['withdrawnReason'] as String?;
  if (withdrawn && (reason == null || reason.isEmpty)) {
    throw const FormatException('A withdrawn scramble needs a reason');
  }
  final kind = json['tileKind'] as String;
  if (kind != 'word' && kind != 'phrase') {
    throw FormatException('Unknown tile kind $kind');
  }
  return ScrambleVerse(
    id: json['id'] as String,
    reference: json['reference'] as String,
    verseId: json['verseId'] as String,
    text: text,
    tileKind: kind,
    tokens: tokens,
    withdrawn: withdrawn,
    withdrawnReason: reason,
    book: readPackBook(json),
    teaching: readPackTeaching(json),
  );
}

int _mix(int seed, String questionId) {
  var hash = seed.abs() & 0x7fffffff;
  for (final code in questionId.codeUnits) {
    hash = (hash * 33 + code) & 0x7fffffff;
  }
  return hash;
}

bool _sameIds(List<String> left, List<String> right) {
  if (left.length != right.length) return false;
  for (var index = 0; index < left.length; index++) {
    if (left[index] != right[index]) return false;
  }
  return true;
}
