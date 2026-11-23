import 'dart:convert';

/// Name That Book practice scoring.
///
/// The shown words do not include the book name. A correct book is 100
/// practice XP. A wrong book is 0. A miss does not block a later correct
/// answer, and the same quotation does not grant XP twice. The reference
/// appears after the answer.
const nameThatBookXpCorrect = 100;
const nameThatBookRoundSize = 3;
const nameThatBookGameId = 'name-that-book';

enum BookPhase { idle, playing, complete }

enum BookHome { none, playing, complete }

class BookEvidence {
  const BookEvidence({
    required this.reference,
    required this.verseId,
    required this.text,
    required this.spanStart,
    required this.spanEnd,
  });

  final String reference;
  final String verseId;
  final String text;
  final int spanStart;
  final int spanEnd;
}

class BookItem {
  const BookItem({
    required this.id,
    required this.quotation,
    required this.options,
    required this.answer,
    required this.evidence,
    required this.withdrawn,
    this.withdrawnReason,
  });

  final String id;
  final String quotation;
  final List<String> options;
  final String answer;
  final BookEvidence evidence;
  final bool withdrawn;
  final String? withdrawnReason;
}

class NameThatBookPack {
  const NameThatBookPack({
    required this.packId,
    required this.editionLabel,
    required this.rightsStatus,
    required this.practiceOnly,
    required this.independentReview,
    required this.xpCorrect,
    required this.items,
  });

  final String packId;
  final String editionLabel;
  final String rightsStatus;
  final bool practiceOnly;
  final bool independentReview;
  final int xpCorrect;
  final List<BookItem> items;

  BookItem? tryById(String id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  static NameThatBookPack fromJsonString(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Name That Book pack root must be an object');
    }
    return NameThatBookPack.fromJson(decoded);
  }

  factory NameThatBookPack.fromJson(Map<String, Object?> json) {
    final scoring = json['scoring'];
    if (scoring is! Map<String, Object?>) throw const FormatException('scoring must be an object');
    final correct = scoring['correct'] as int;
    if (correct < 0 || scoring['incorrect'] != 0) {
      throw const FormatException('Name That Book scoring must not award negative XP');
    }
    final seen = <String>{};
    final items = <BookItem>[];
    for (final entry in json['items'] as List<Object?>) {
      if (entry is! Map<String, Object?>) throw const FormatException('Each book item must be an object');
      final item = _item(entry);
      if (!seen.add(item.id)) throw FormatException('Duplicate book item ${item.id}');
      items.add(item);
    }
    return NameThatBookPack(
      packId: json['packId'] as String,
      editionLabel: json['editionLabel'] as String,
      rightsStatus: json['rightsStatus'] as String,
      practiceOnly: json['practiceOnly'] as bool,
      independentReview: json['independentReview'] as bool,
      xpCorrect: correct,
      items: items,
    );
  }
}

List<BookItem> activeBookItems(NameThatBookPack pack) {
  return [for (final item in pack.items) if (!item.withdrawn) item];
}

List<BookItem> nameThatBookSessionForSeed(NameThatBookPack pack, int seed) {
  final active = activeBookItems(pack);
  if (active.length < nameThatBookRoundSize) {
    throw StateError('Name That Book needs at least $nameThatBookRoundSize active quotations');
  }
  final start = seed.abs() % active.length;
  return [for (var offset = 0; offset < nameThatBookRoundSize; offset++) active[(start + offset) % active.length]];
}

bool bookMatches(BookItem item, String option) => option == item.answer;

int xpForBook({required bool correct}) => correct ? nameThatBookXpCorrect : 0;

BookHome bookHomeFrom(String? raw) {
  if (raw == null || raw.isEmpty) return BookHome.none;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) return BookHome.none;
    return switch (decoded['phase']) {
      'playing' => BookHome.playing,
      'complete' => BookHome.complete,
      _ => BookHome.none,
    };
  } catch (_) {
    return BookHome.none;
  }
}

BookItem _item(Map<String, Object?> json) {
  final options = [for (final option in json['options'] as List<Object?>) option as String];
  final answer = json['answer'] as String;
  final quotation = json['quotation'] as String;
  if (options.length != 4 || !options.contains(answer)) {
    throw const FormatException('A book question needs four options, including the book');
  }
  if (json['withdrawn'] != true && quotation.toLowerCase().contains(answer.toLowerCase())) {
    throw FormatException('${json['id']} quotation contains the book name');
  }
  final evidence = json['evidence'];
  if (evidence is! Map<String, Object?>) throw const FormatException('Book evidence must be an object');
  return BookItem(
    id: json['id'] as String,
    quotation: quotation,
    options: options,
    answer: answer,
    evidence: BookEvidence(
      reference: evidence['reference'] as String,
      verseId: evidence['verseId'] as String,
      text: evidence['text'] as String,
      spanStart: evidence['spanStart'] as int,
      spanEnd: evidence['spanEnd'] as int,
    ),
    withdrawn: json['withdrawn'] as bool,
    withdrawnReason: json['withdrawnReason'] as String?,
  );
}
