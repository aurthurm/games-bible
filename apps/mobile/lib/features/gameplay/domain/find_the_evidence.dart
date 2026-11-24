import 'dart:convert';
import 'dart:math';

import '../../home/book_choice.dart';
import 'pack_note.dart';

/// Find the Evidence practice scoring.
///
/// The player chooses the one passage that contains the claim's supporting
/// span. A correct choice is 100 practice XP. A wrong choice is 0. The span
/// is highlighted only after the choice is settled. Writing an explanation
/// is not part of this round.
const evidenceXpCorrect = 100;
const evidenceRoundSize = 3;
const findTheEvidenceGameId = 'find-the-evidence';

enum EvidenceHome { none, playing, complete }

class EvidencePassage {
  const EvidencePassage({
    required this.passageId,
    required this.reference,
    required this.verseId,
    required this.text,
    required this.spanStart,
    required this.spanEnd,
    this.book,
  });

  final String passageId;
  final String reference;
  final String verseId;
  final String text;
  final int? spanStart;
  final int? spanEnd;
  final String? book;

  String? get span {
    if (spanStart == null || spanEnd == null) return null;
    return text.substring(spanStart!, spanEnd!);
  }
}

class EvidenceItem {
  const EvidenceItem({
    required this.id,
    required this.claim,
    required this.correctPassageId,
    required this.passages,
    required this.withdrawn,
    this.withdrawnReason,
    this.book,
    this.teaching,
  });

  final String id;
  final String claim;
  final String correctPassageId;
  final List<EvidencePassage> passages;
  final bool withdrawn;
  final String? withdrawnReason;
  final String? book;
  final String? teaching;

  EvidencePassage get correct {
    return passages.firstWhere((passage) => passage.passageId == correctPassageId);
  }
}

class FindTheEvidencePack {
  const FindTheEvidencePack({
    required this.packId,
    required this.editionLabel,
    required this.rightsStatus,
    required this.practiceOnly,
    required this.independentReview,
    required this.explanationMode,
    required this.xpCorrect,
    required this.items,
  });

  final String packId;
  final String editionLabel;
  final String rightsStatus;
  final bool practiceOnly;
  final bool independentReview;
  final bool explanationMode;
  final int xpCorrect;
  final List<EvidenceItem> items;

  EvidenceItem? tryById(String id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  static FindTheEvidencePack fromJsonString(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Find the Evidence pack root must be an object');
    }
    return FindTheEvidencePack.fromJson(decoded);
  }

  factory FindTheEvidencePack.fromJson(Map<String, Object?> json) {
    final scoring = json['scoring'];
    if (scoring is! Map<String, Object?>) {
      throw const FormatException('scoring must be an object');
    }
    final seen = <String>{};
    final items = <EvidenceItem>[];
    for (final entry in json['items'] as List<Object?>) {
      if (entry is! Map<String, Object?>) {
        throw const FormatException('Each evidence item must be an object');
      }
      final item = _item(entry);
      if (!seen.add(item.id)) throw FormatException('Duplicate evidence item ${item.id}');
      items.add(item);
    }
    final correct = scoring['correct'] as int;
    if (correct < 0 || scoring['incorrect'] != 0) {
      throw const FormatException('Evidence scoring must not award negative XP');
    }
    return FindTheEvidencePack(
      packId: json['packId'] as String,
      editionLabel: json['editionLabel'] as String,
      rightsStatus: json['rightsStatus'] as String,
      practiceOnly: json['practiceOnly'] as bool,
      independentReview: json['independentReview'] as bool,
      explanationMode: json['explanationMode'] as bool,
      xpCorrect: correct,
      items: items,
    );
  }
}

int xpForEvidence({required bool correct}) => correct ? evidenceXpCorrect : 0;

bool evidenceMatches(EvidenceItem item, String? passageId) {
  return passageId != null && passageId == item.correctPassageId;
}

List<EvidencePassage> orderedPassages(EvidenceItem item, int seed) {
  final copy = [...item.passages];
  final random = Random(_mix(seed, item.id));
  for (var index = copy.length - 1; index > 0; index--) {
    final swap = random.nextInt(index + 1);
    final current = copy[index];
    copy[index] = copy[swap];
    copy[swap] = current;
  }
  return copy;
}

List<EvidenceItem> evidenceSessionForSeed(FindTheEvidencePack pack, int seed, {String? book}) {
  final active = [
    for (final item in pack.items)
      if (!item.withdrawn && inChosenBook(item.book, book)) item,
  ];
  if (active.length < evidenceRoundSize) {
    throw StateError('Find the Evidence needs at least $evidenceRoundSize active claims');
  }
  final start = seed.abs() % active.length;
  return [
    for (var offset = 0; offset < evidenceRoundSize; offset++)
      active[(start + offset) % active.length],
  ];
}

EvidenceHome evidenceHomeFrom(String? raw) {
  if (raw == null || raw.isEmpty) return EvidenceHome.none;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) return EvidenceHome.none;
    return switch (decoded['phase']) {
      'playing' => EvidenceHome.playing,
      'complete' => EvidenceHome.complete,
      _ => EvidenceHome.none,
    };
  } catch (_) {
    return EvidenceHome.none;
  }
}

EvidenceItem _item(Map<String, Object?> json) {
  final passages = <EvidencePassage>[];
  final seen = <String>{};
  for (final entry in json['passages'] as List<Object?>) {
    if (entry is! Map<String, Object?>) {
      throw const FormatException('A passage must be an object');
    }
    final passage = _passage(entry);
    if (!seen.add(passage.passageId)) {
      throw FormatException('Duplicate passage ${passage.passageId}');
    }
    passages.add(passage);
  }
  if (passages.length != 3) {
    throw const FormatException('Each claim needs exactly three passages');
  }
  final correctId = json['correctPassageId'] as String;
  final correct = passages.where((passage) => passage.passageId == correctId).toList();
  if (correct.length != 1 || correct.single.span == null) {
    throw FormatException('Claim ${json['id']} needs one supporting span');
  }
  final withdrawn = json['withdrawn'] as bool;
  final reason = json['withdrawnReason'] as String?;
  if (withdrawn && (reason == null || reason.isEmpty)) {
    throw const FormatException('A withdrawn evidence item needs a reason');
  }
  if (!withdrawn) {
    final span = correct.single.span!;
    for (final passage in passages) {
      if (passage.passageId == correctId) continue;
      if (passage.text.contains(span)) {
        throw FormatException('Distractor ${passage.reference} also contains the supporting span');
      }
    }
  }
  return EvidenceItem(
    id: json['id'] as String,
    claim: json['claim'] as String,
    correctPassageId: correctId,
    passages: passages,
    withdrawn: withdrawn,
    withdrawnReason: reason,
    book: readPackBook(json) ?? correct.single.book,
    teaching: readPackTeaching(json),
  );
}

EvidencePassage _passage(Map<String, Object?> json) {
  final text = json['text'] as String;
  final start = json['spanStart'] as int?;
  final end = json['spanEnd'] as int?;
  if ((start == null) != (end == null)) {
    throw const FormatException('A span needs both ends');
  }
  if (start != null && (start < 0 || end! > text.length || start >= end)) {
    throw FormatException('Span is outside ${json['reference']}');
  }
  return EvidencePassage(
    passageId: json['passageId'] as String,
    reference: json['reference'] as String,
    verseId: json['verseId'] as String,
    text: text,
    spanStart: start,
    spanEnd: end,
    book: readPackBook(json),
  );
}

int _mix(int seed, String itemId) {
  var hash = seed.abs() & 0x7fffffff;
  for (final code in itemId.codeUnits) {
    hash = (hash * 33 + code) & 0x7fffffff;
  }
  return hash;
}
