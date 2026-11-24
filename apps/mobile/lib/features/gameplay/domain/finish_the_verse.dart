import 'dart:convert';
import 'dart:math';

import '../../home/book_choice.dart';
import 'pack_note.dart';

/// Local practice rules for Finish the Verse.
///
/// A correct answer without a hint scores 100 practice XP. A correct answer
/// after the one hint scores 60. An incorrect answer scores 0. XP is never
/// negative. Awarding the same question again grants 0 so a retry cannot
/// duplicate XP. Practice ignores capitalisation and punctuation. Exact
/// memory keeps both, and only declared aliases are extra accepted forms.
const int xpCorrect = 100;
const int xpHinted = 60;
const finishTheVerseGameId = 'finish-the-verse';

const String practiceRules =
    'Practice ignores capitalisation and punctuation. Extra spaces do not matter. A declared alias, such as a hyphenated form, is accepted.';

const String exactMemoryRules =
    'Exact memory keeps capitalisation and punctuation. Spaces at the ends are ignored, and a run of spaces counts as one space. Only the verse wording or a declared exact alias is accepted.';

enum PromptKind { selectOne, selectMultiple, typedRecall }

class Blank {
  const Blank({
    required this.index,
    required this.start,
    required this.end,
    required this.answer,
    required this.aliases,
    required this.options,
  });

  final int index;
  final int start;
  final int end;
  final String answer;
  final List<String> aliases;
  final List<String> options;
}

class VerseQuestion {
  const VerseQuestion({
    required this.id,
    required this.reference,
    required this.verseId,
    required this.text,
    required this.kind,
    required this.blanks,
    required this.withdrawn,
    this.withdrawnReason,
    this.book,
    this.teaching,
  });

  final String id;
  final String reference;
  final String verseId;
  final String text;
  final PromptKind kind;
  final List<Blank> blanks;
  final bool withdrawn;
  final String? withdrawnReason;
  final String? book;
  final String? teaching;
}

class FinishTheVersePack {
  const FinishTheVersePack({
    required this.packId,
    required this.revision,
    required this.gameId,
    required this.translationId,
    required this.editionLabel,
    required this.rightsStatus,
    required this.practiceOnly,
    required this.independentReview,
    required this.reviewedBy,
    required this.xpCorrect,
    required this.xpHinted,
    required this.xpIncorrect,
    required this.items,
  });

  final String packId;
  final int revision;
  final String gameId;
  final String translationId;
  final String editionLabel;
  final String rightsStatus;
  final bool practiceOnly;
  final bool independentReview;
  final String reviewedBy;
  final int xpCorrect;
  final int xpHinted;
  final int xpIncorrect;
  final List<VerseQuestion> items;

  VerseQuestion? tryById(String id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  static FinishTheVersePack fromJsonString(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Pack root must be an object');
    }
    return FinishTheVersePack.fromJson(decoded);
  }

  factory FinishTheVersePack.fromJson(Map<String, Object?> json) {
    final scoring = _map(json, 'scoring');
    final itemsJson = _list(json, 'items');
    final items = <VerseQuestion>[];
    final seen = <String>{};
    for (final entry in itemsJson) {
      if (entry is! Map<String, Object?>) {
        throw const FormatException('Each pack item must be an object');
      }
      final question = _question(entry);
      if (!seen.add(question.id)) {
        throw FormatException('Duplicate question id ${question.id}');
      }
      items.add(question);
    }
    final pack = FinishTheVersePack(
      packId: _string(json, 'packId'),
      revision: _int(json, 'revision'),
      gameId: _string(json, 'gameId'),
      translationId: _string(json, 'translationId'),
      editionLabel: _string(json, 'editionLabel'),
      rightsStatus: _string(json, 'rightsStatus'),
      practiceOnly: _bool(json, 'practiceOnly'),
      independentReview: _bool(json, 'independentReview'),
      reviewedBy: _string(json, 'reviewedBy'),
      xpCorrect: _int(scoring, 'correct'),
      xpHinted: _int(scoring, 'correctWithHint'),
      xpIncorrect: _int(scoring, 'incorrect'),
      items: items,
    );
    if (pack.xpIncorrect != 0 || pack.xpCorrect < 0 || pack.xpHinted < 0) {
      throw const FormatException('Scoring must not award negative XP');
    }
    return pack;
  }
}

class Grade {
  const Grade({required this.correct, required this.xp, this.validationError});

  final bool correct;
  final int xp;
  final String? validationError;

  bool get accepted => validationError == null;
}

class VerseSpan {
  const VerseSpan(this.text, {required this.isBlank, this.blankIndex});

  final String text;
  final bool isBlank;
  final int? blankIndex;
}

int xpFor({required bool correct, required bool hintUsed}) {
  if (!correct) return 0;
  return hintUsed ? xpHinted : xpCorrect;
}

String normalizePractice(String value) {
  final folded = value
      .trim()
      .toLowerCase()
      .replaceAll('’', "'")
      .replaceAll('‘', "'")
      .replaceAll('-', ' ');
  final stripped = folded.replaceAll(RegExp(r"[^a-z0-9'\s]"), '');
  return stripped.replaceAll(RegExp(r'\s+'), ' ').trim();
}

String normalizeExact(String value) {
  return value.trim().replaceAll(RegExp(r'\s+'), ' ');
}

bool matchesTyped(String response, Blank blank, {required bool exactMemory}) {
  final accepted = [blank.answer, ...blank.aliases];
  if (exactMemory) {
    final got = normalizeExact(response);
    return accepted.map(normalizeExact).contains(got);
  }
  final got = normalizePractice(response);
  if (got.isEmpty) return false;
  return accepted.map(normalizePractice).contains(got);
}

Grade gradeQuestion({
  required VerseQuestion question,
  required Map<int, String> responses,
  required bool hintUsed,
  required bool exactMemory,
}) {
  final missing = question.blanks.any(
    (blank) => (responses[blank.index] ?? '').trim().isEmpty,
  );
  if (missing) {
    final message = question.kind == PromptKind.typedRecall
        ? 'Enter the missing words to continue.'
        : 'Choose a word for every blank to continue.';
    return Grade(correct: false, xp: 0, validationError: message);
  }
  final correct = question.blanks.every((blank) {
    final response = responses[blank.index] ?? '';
    if (question.kind == PromptKind.typedRecall) {
      return matchesTyped(response, blank, exactMemory: exactMemory);
    }
    return response == blank.answer;
  });
  return Grade(correct: correct, xp: xpFor(correct: correct, hintUsed: hintUsed));
}

List<String> orderedOptions({
  required List<String> options,
  required int seed,
  required String questionId,
  required int blankIndex,
}) {
  final copy = [...options];
  final random = Random(_mix(seed, questionId, blankIndex));
  for (var index = copy.length - 1; index > 0; index--) {
    final swap = random.nextInt(index + 1);
    final current = copy[index];
    copy[index] = copy[swap];
    copy[swap] = current;
  }
  return copy;
}

List<String> hintOptions(Blank blank) {
  final distractor = blank.options.firstWhere((option) => option != blank.answer);
  return [blank.answer, distractor];
}

List<String> visibleOptions({
  required Blank blank,
  required List<String> ordered,
  required bool hintUsed,
}) {
  if (!hintUsed) return ordered;
  final kept = hintOptions(blank).toSet();
  return ordered.where(kept.contains).toList();
}

String typedHint(String answer) {
  final letters = answer.replaceAll(RegExp(r'[^A-Za-z]'), '');
  final first = letters.isEmpty ? '?' : letters[0].toUpperCase();
  return 'Hint: starts with $first and has ${letters.length} letters. Spaces and punctuation are not counted.';
}

List<VerseSpan> presentVerse({
  required String text,
  required List<Blank> blanks,
  required Map<int, String> filled,
}) {
  final ordered = [...blanks]..sort((a, b) => a.start.compareTo(b.start));
  final spans = <VerseSpan>[];
  var cursor = 0;
  for (final blank in ordered) {
    if (blank.start < cursor || blank.end > text.length || blank.start > blank.end) {
      throw StateError('Blank ${blank.index} is outside the verse');
    }
    if (blank.start > cursor) {
      spans.add(VerseSpan(text.substring(cursor, blank.start), isBlank: false));
    }
    final response = filled[blank.index];
    final hidden = response == null || response.isEmpty;
    spans.add(
      VerseSpan(
        hidden ? '________' : response,
        isBlank: hidden,
        blankIndex: blank.index,
      ),
    );
    cursor = blank.end;
  }
  if (cursor < text.length) {
    spans.add(VerseSpan(text.substring(cursor), isBlank: false));
  }
  return spans;
}

List<VerseQuestion> sessionForSeed(FinishTheVersePack pack, int seed, {String? book}) {
  final active = [
    for (final item in pack.items)
      if (!item.withdrawn && inChosenBook(item.book, book)) item,
  ];
  List<VerseQuestion> ofKind(PromptKind kind) {
    return active.where((item) => item.kind == kind).toList();
  }

  final selects = ofKind(PromptKind.selectOne);
  final multiples = ofKind(PromptKind.selectMultiple);
  final typed = ofKind(PromptKind.typedRecall);
  if (selects.length < 2 || multiples.length < 2 || typed.length < 2) {
    if (book == null || book.isEmpty) {
      throw StateError('Pack needs two active items of each Finish the Verse kind');
    }
    if (active.length < minItemsInBook) {
      throw StateError('This book needs at least $minItemsInBook Finish the Verse items');
    }
    final count = active.length < 6 ? active.length : 6;
    final start = seed.abs() % active.length;
    return [
      for (var offset = 0; offset < count; offset++) active[(start + offset) % active.length],
    ];
  }
  final start = seed.abs() % selects.length;
  VerseQuestion at(List<VerseQuestion> items, int offset) {
    return items[(start + offset) % items.length];
  }

  return [
    at(selects, 0),
    at(selects, 1),
    at(multiples, 0),
    at(multiples, 1),
    at(typed, 0),
    at(typed, 1),
  ];
}

int _mix(int seed, String questionId, int blankIndex) {
  var hash = seed.abs() & 0x7fffffff;
  for (final code in questionId.codeUnits) {
    hash = (hash * 33 + code) & 0x7fffffff;
  }
  return (hash * 33 + blankIndex) & 0x7fffffff;
}

VerseQuestion _question(Map<String, Object?> json) {
  final text = _string(json, 'text');
  final kind = _kind(_string(json, 'kind'));
  final blanksJson = _list(json, 'blanks');
  final blanks = <Blank>[];
  for (var index = 0; index < blanksJson.length; index++) {
    final entry = blanksJson[index];
    if (entry is! Map<String, Object?>) {
      throw const FormatException('Blank must be an object');
    }
    blanks.add(_blank(entry, index, text, kind));
  }
  if (kind == PromptKind.typedRecall && blanks.length != 1) {
    throw const FormatException('Typed recall needs one blank');
  }
  if (kind == PromptKind.selectOne && blanks.length != 1) {
    throw const FormatException('Select-one needs one blank');
  }
  if (kind == PromptKind.selectMultiple && blanks.length < 2) {
    throw const FormatException('Select-multiple needs at least two blanks');
  }
  final withdrawn = _bool(json, 'withdrawn');
  final reason = json['withdrawnReason'] as String?;
  if (withdrawn && (reason == null || reason.isEmpty)) {
    throw const FormatException('A withdrawn item needs a reason');
  }
  return VerseQuestion(
    id: _string(json, 'id'),
    reference: _string(json, 'reference'),
    verseId: _string(json, 'verseId'),
    text: text,
    kind: kind,
    blanks: blanks,
    withdrawn: withdrawn,
    withdrawnReason: reason,
    book: readPackBook(json),
    teaching: readPackTeaching(json),
  );
}

Blank _blank(
  Map<String, Object?> json,
  int index,
  String text,
  PromptKind kind,
) {
  final start = _int(json, 'start');
  final end = _int(json, 'end');
  final answer = _string(json, 'answer');
  if (start < 0 || end > text.length || text.substring(start, end) != answer) {
    throw FormatException('Blank "$answer" does not match the verse text');
  }
  final options = _strings(json, 'options');
  final aliases = _strings(json, 'aliases');
  final choice = kind != PromptKind.typedRecall;
  if (choice && (options.length != 4 || !options.contains(answer))) {
    throw FormatException('Choice blank "$answer" needs four options including the answer');
  }
  if (!choice && options.isNotEmpty) {
    throw const FormatException('Typed recall does not use choice options');
  }
  return Blank(
    index: index,
    start: start,
    end: end,
    answer: answer,
    aliases: aliases,
    options: options,
  );
}

PromptKind _kind(String raw) {
  return switch (raw) {
    'select-one' => PromptKind.selectOne,
    'select-multiple' => PromptKind.selectMultiple,
    'typed-recall' => PromptKind.typedRecall,
    _ => throw FormatException('Unknown prompt kind $raw'),
  };
}

Map<String, Object?> _map(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! Map<String, Object?>) {
    throw FormatException('$key must be an object');
  }
  return value;
}

List<Object?> _list(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! List<Object?>) {
    throw FormatException('$key must be a list');
  }
  return value;
}

List<String> _strings(Map<String, Object?> json, String key) {
  return [for (final entry in _list(json, key)) entry as String];
}

String _string(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String || value.isEmpty) {
    throw FormatException('$key must be a non-empty string');
  }
  return value;
}

int _int(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! int) throw FormatException('$key must be an integer');
  return value;
}

bool _bool(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! bool) throw FormatException('$key must be a boolean');
  return value;
}
