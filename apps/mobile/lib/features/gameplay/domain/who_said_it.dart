import 'dart:convert';

/// Who Said It? practice scoring.
///
/// The quotation is shown first. A correct speaker is 100 practice XP. A
/// wrong name is 0. A miss does not block a later correct answer, and the
/// same quotation does not grant XP twice. No portrait is shown. The full
/// verse, and whether the person speaks or the narration reports the words,
/// appear after the answer.
const whoSaidItXpCorrect = 100;
const whoSaidItRoundSize = 3;
const whoSaidItGameId = 'who-said-it';

enum WhoSaidPhase { idle, playing, complete }

enum WhoSaidHome { none, playing, complete }

enum SpeechKind { narration, direct }

class SaidEvidence {
  const SaidEvidence({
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

  String get span => text.substring(spanStart, spanEnd);
}

class WhoSaidItem {
  const WhoSaidItem({
    required this.id,
    required this.quotation,
    required this.speech,
    required this.note,
    required this.options,
    required this.answer,
    required this.speakerNote,
    required this.evidence,
    required this.withdrawn,
    this.withdrawnReason,
  });

  final String id;
  final String quotation;
  final SpeechKind speech;
  final String note;
  final List<String> options;
  final String answer;
  final String speakerNote;
  final SaidEvidence evidence;
  final bool withdrawn;
  final String? withdrawnReason;
}

class WhoSaidPack {
  const WhoSaidPack({
    required this.packId,
    required this.editionLabel,
    required this.rightsStatus,
    required this.practiceOnly,
    required this.independentReview,
    required this.portraits,
    required this.xpCorrect,
    required this.items,
  });

  final String packId;
  final String editionLabel;
  final String rightsStatus;
  final bool practiceOnly;
  final bool independentReview;
  final bool portraits;
  final int xpCorrect;
  final List<WhoSaidItem> items;

  WhoSaidItem? tryById(String id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  static WhoSaidPack fromJsonString(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Who Said It pack root must be an object');
    }
    return WhoSaidPack.fromJson(decoded);
  }

  factory WhoSaidPack.fromJson(Map<String, Object?> json) {
    if (json['portraits'] != false) {
      throw const FormatException('Who Said It must not use portraits');
    }
    final scoring = json['scoring'];
    if (scoring is! Map<String, Object?>) throw const FormatException('scoring must be an object');
    final correct = scoring['correct'] as int;
    if (correct < 0 || scoring['incorrect'] != 0) {
      throw const FormatException('Who Said It scoring must not award negative XP');
    }
    final seen = <String>{};
    final items = <WhoSaidItem>[];
    for (final entry in json['items'] as List<Object?>) {
      if (entry is! Map<String, Object?>) throw const FormatException('Each quotation must be an object');
      final item = _item(entry);
      if (!seen.add(item.id)) throw FormatException('Duplicate quotation ${item.id}');
      items.add(item);
    }
    return WhoSaidPack(
      packId: json['packId'] as String,
      editionLabel: json['editionLabel'] as String,
      rightsStatus: json['rightsStatus'] as String,
      practiceOnly: json['practiceOnly'] as bool,
      independentReview: json['independentReview'] as bool,
      portraits: false,
      xpCorrect: correct,
      items: items,
    );
  }
}

List<WhoSaidItem> activeSayings(WhoSaidPack pack) {
  return [for (final item in pack.items) if (!item.withdrawn) item];
}

List<WhoSaidItem> whoSaidSessionForSeed(WhoSaidPack pack, int seed) {
  final active = activeSayings(pack);
  if (active.length < whoSaidItRoundSize) {
    throw StateError('Who Said It needs at least $whoSaidItRoundSize active quotations');
  }
  final start = seed.abs() % active.length;
  return [for (var offset = 0; offset < whoSaidItRoundSize; offset++) active[(start + offset) % active.length]];
}

bool whoSaidMatches(WhoSaidItem item, String option) => option == item.answer;

int xpForWhoSaid({required bool correct}) => correct ? whoSaidItXpCorrect : 0;

WhoSaidHome whoSaidHomeFrom(String? raw) {
  if (raw == null || raw.isEmpty) return WhoSaidHome.none;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) return WhoSaidHome.none;
    return switch (decoded['phase']) {
      'playing' => WhoSaidHome.playing,
      'complete' => WhoSaidHome.complete,
      _ => WhoSaidHome.none,
    };
  } catch (_) {
    return WhoSaidHome.none;
  }
}

WhoSaidItem _item(Map<String, Object?> json) {
  final options = [for (final option in json['options'] as List<Object?>) option as String];
  final answer = json['answer'] as String;
  final quotation = json['quotation'] as String;
  final note = json['note'] as String;
  if (options.length != 4 || !options.contains(answer)) {
    throw const FormatException('A quotation needs four options, including the speaker');
  }
  if (json['withdrawn'] != true && (quotation.contains(answer) || note.contains(answer))) {
    throw FormatException('${json['id']} shows the speaker before the answer');
  }
  final evidence = json['evidence'];
  if (evidence is! Map<String, Object?>) throw const FormatException('Saying evidence must be an object');
  return WhoSaidItem(
    id: json['id'] as String,
    quotation: quotation,
    speech: json['speech'] == 'narration' ? SpeechKind.narration : SpeechKind.direct,
    note: note,
    options: options,
    answer: answer,
    speakerNote: json['speakerNote'] as String,
    evidence: SaidEvidence(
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
