import 'dart:convert';

/// Who Knows the Chapter? practice scoring.
///
/// The chapter stays on screen. This build is open book and says so. A
/// correct option is 100 practice XP. A wrong option is 0. A miss does not
/// block a later correct answer, and the same question does not grant XP twice.
const chapterXpCorrect = 100;
const chapterGameId = 'who-knows-the-chapter';

enum ChapterPhase { idle, playing, complete }

enum ChapterHome { none, playing, complete }

class ChapterVerse {
  const ChapterVerse({
    required this.verse,
    required this.reference,
    required this.verseId,
    required this.text,
    this.spanStart,
    this.spanEnd,
  });

  final int verse;
  final String reference;
  final String verseId;
  final String text;
  final int? spanStart;
  final int? spanEnd;

  String? get span {
    if (spanStart == null || spanEnd == null) return null;
    return text.substring(spanStart!, spanEnd!);
  }
}

class ChapterQuestion {
  const ChapterQuestion({
    required this.id,
    required this.prompt,
    required this.options,
    required this.answer,
    required this.evidence,
  });

  final String id;
  final String prompt;
  final List<String> options;
  final String answer;
  final ChapterVerse evidence;
}

class ChapterItem {
  const ChapterItem({
    required this.id,
    required this.reference,
    required this.verses,
    required this.questions,
    required this.withdrawn,
    this.withdrawnReason,
  });

  final String id;
  final String reference;
  final List<ChapterVerse> verses;
  final List<ChapterQuestion> questions;
  final bool withdrawn;
  final String? withdrawnReason;
}

class ChapterPack {
  const ChapterPack({
    required this.packId,
    required this.editionLabel,
    required this.rightsStatus,
    required this.practiceOnly,
    required this.independentReview,
    required this.openBook,
    required this.xpCorrect,
    required this.items,
    this.hidden = false,
  });

  final String packId;
  final String editionLabel;
  final String rightsStatus;
  final bool practiceOnly;
  final bool independentReview;
  final bool openBook;
  final int xpCorrect;
  final List<ChapterItem> items;
  final bool hidden;

  ChapterItem? tryById(String id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  static ChapterPack fromJsonString(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Chapter pack root must be an object');
    }
    return ChapterPack.fromJson(decoded);
  }

  factory ChapterPack.fromJson(Map<String, Object?> json) {
    if (json['openBook'] != true) {
      throw const FormatException('This chapter round must stay open book');
    }
    final scoring = json['scoring'];
    if (scoring is! Map<String, Object?>) {
      throw const FormatException('scoring must be an object');
    }
    final correct = scoring['correct'] as int;
    if (correct < 0 || scoring['incorrect'] != 0) {
      throw const FormatException('Chapter scoring must not award negative XP');
    }
    final seen = <String>{};
    final items = <ChapterItem>[];
    for (final entry in json['items'] as List<Object?>) {
      if (entry is! Map<String, Object?>) {
        throw const FormatException('Each chapter must be an object');
      }
      final item = _item(entry);
      if (!seen.add(item.id)) throw FormatException('Duplicate chapter ${item.id}');
      items.add(item);
    }
    return ChapterPack(
      packId: json['packId'] as String,
      editionLabel: json['editionLabel'] as String,
      rightsStatus: json['rightsStatus'] as String,
      practiceOnly: json['practiceOnly'] as bool,
      independentReview: json['independentReview'] as bool,
      openBook: true,
      xpCorrect: correct,
      items: items,
      hidden: json['hidden'] == true,
    );
  }
}

List<ChapterItem> activeChapters(ChapterPack pack) {
  return [for (final item in pack.items) if (!item.withdrawn) item];
}

ChapterItem chapterForSeed(ChapterPack pack, int seed) {
  final active = activeChapters(pack);
  if (active.isEmpty) throw StateError('Who Knows the Chapter? has no active chapter');
  return active[seed.abs() % active.length];
}

bool chapterAnswerMatches(ChapterQuestion question, String option) => option == question.answer;

int xpForChapter({required bool correct}) => correct ? chapterXpCorrect : 0;

ChapterHome chapterHomeFrom(String? raw) {
  if (raw == null || raw.isEmpty) return ChapterHome.none;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) return ChapterHome.none;
    return switch (decoded['phase']) {
      'playing' => ChapterHome.playing,
      'complete' => ChapterHome.complete,
      _ => ChapterHome.none,
    };
  } catch (_) {
    return ChapterHome.none;
  }
}

ChapterItem _item(Map<String, Object?> json) {
  final verses = <ChapterVerse>[];
  for (final entry in json['verses'] as List<Object?>) {
    if (entry is! Map<String, Object?>) throw const FormatException('A chapter verse must be an object');
    verses.add(_verse(entry));
  }
  final questions = <ChapterQuestion>[];
  final seen = <String>{};
  for (final entry in json['questions'] as List<Object?>) {
    if (entry is! Map<String, Object?>) throw const FormatException('A chapter question must be an object');
    final question = _question(entry);
    if (!seen.add(question.id)) throw FormatException('Duplicate question ${question.id}');
    if (question.prompt.contains(question.answer)) {
      throw FormatException('${question.id} prompt contains the answer');
    }
    questions.add(question);
  }
  if (verses.isEmpty || questions.isEmpty) {
    throw const FormatException('A chapter needs verses and questions');
  }
  return ChapterItem(
    id: json['id'] as String,
    reference: json['reference'] as String,
    verses: verses,
    questions: questions,
    withdrawn: json['withdrawn'] as bool,
    withdrawnReason: json['withdrawnReason'] as String?,
  );
}

ChapterQuestion _question(Map<String, Object?> json) {
  final options = [for (final option in json['options'] as List<Object?>) option as String];
  final answer = json['answer'] as String;
  if (options.length != 4 || !options.contains(answer)) {
    throw const FormatException('A chapter question needs four options, including the answer');
  }
  final evidence = json['evidence'];
  if (evidence is! Map<String, Object?>) throw const FormatException('Chapter evidence must be an object');
  return ChapterQuestion(
    id: json['id'] as String,
    prompt: json['prompt'] as String,
    options: options,
    answer: answer,
    evidence: _verse(evidence),
  );
}

ChapterVerse _verse(Map<String, Object?> json) {
  return ChapterVerse(
    verse: json['verse'] as int,
    reference: json['reference'] as String,
    verseId: json['verseId'] as String,
    text: json['text'] as String,
    spanStart: json['spanStart'] as int?,
    spanEnd: json['spanEnd'] as int?,
  );
}
