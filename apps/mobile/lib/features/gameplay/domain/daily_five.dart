import 'dart:convert';

import 'find_the_evidence.dart';
import 'finish_the_verse.dart';
import 'memory_due.dart';
import 'verse_scramble.dart';
import 'who_am_i.dart';

/// Daily Bible Five is a playlist, not a new engine.
///
/// The same local date always deals the same five steps from the packs
/// already installed: Finish the Verse, Who Am I?, Verse Scramble, Find the
/// Evidence, and a second Who Am I?. A finished day does not grant XP again.
/// A missed day is replaced by today and is not sold back.
const dailyFiveGameId = 'daily-five';
const dailyCohort = 'local-guest';

enum DailyKind { finish, who, scramble, evidence }

class DailyStep {
  const DailyStep({
    required this.kind,
    required this.itemId,
    required this.title,
    required this.done,
    required this.correct,
    required this.xpGranted,
  });

  final DailyKind kind;
  final String itemId;
  final String title;
  final bool done;
  final bool correct;
  final int xpGranted;

  DailyStep copyWith({bool? done, bool? correct, int? xpGranted}) {
    return DailyStep(
      kind: kind,
      itemId: itemId,
      title: title,
      done: done ?? this.done,
      correct: correct ?? this.correct,
      xpGranted: xpGranted ?? this.xpGranted,
    );
  }

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'itemId': itemId,
    'title': title,
    'done': done,
    'correct': correct,
    'xpGranted': xpGranted,
  };

  factory DailyStep.fromJson(Map<String, Object?> json) {
    return DailyStep(
      kind: DailyKind.values.byName(json['kind'] as String),
      itemId: json['itemId'] as String,
      title: json['title'] as String,
      done: json['done'] as bool,
      correct: json['correct'] as bool,
      xpGranted: json['xpGranted'] as int,
    );
  }
}

class DailyTrail {
  const DailyTrail({
    required this.date,
    required this.seed,
    required this.steps,
    required this.index,
    required this.completed,
    this.server = false,
  });

  final String date;
  final int seed;
  final List<DailyStep> steps;
  final int index;
  final bool completed;

  /// True when the server dealt this day, so the result is shared and sent back.
  final bool server;

  int get xp => steps.fold(0, (sum, step) => sum + step.xpGranted);

  DailyStep? get current => completed || index >= steps.length ? null : steps[index];

  DailyTrail copyWith({List<DailyStep>? steps, int? index, bool? completed}) {
    return DailyTrail(
      date: date,
      seed: seed,
      steps: steps ?? this.steps,
      index: index ?? this.index,
      completed: completed ?? this.completed,
      server: server,
    );
  }

  Map<String, Object?> toJson() => {
    'date': date,
    'seed': seed,
    'cohort': dailyCohort,
    'steps': [for (final step in steps) step.toJson()],
    'index': index,
    'completed': completed,
    'server': server,
  };

  factory DailyTrail.fromJson(Map<String, Object?> json) {
    return DailyTrail(
      date: json['date'] as String,
      seed: json['seed'] as int,
      steps: [
        for (final step in json['steps'] as List<Object?>)
          DailyStep.fromJson(step as Map<String, Object?>),
      ],
      index: json['index'] as int,
      completed: json['completed'] as bool,
      server: json['server'] as bool? ?? false,
    );
  }

  String encode() => jsonEncode(toJson());

  factory DailyTrail.decode(String raw) {
    return DailyTrail.fromJson(jsonDecode(raw) as Map<String, Object?>);
  }
}

int dailySeed(String isoDate) {
  var hash = 0;
  for (final code in isoDate.codeUnits) {
    hash = (hash * 33 + code) & 0x7fffffff;
  }
  return hash;
}

String isoDate(DateTime date) {
  final local = date.toLocal();
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  return '${local.year}-$month-$day';
}

DailyTrail buildDailyTrail({
  required String date,
  required FinishTheVersePack finish,
  required WhoAmIPack who,
  required VerseScramblePack scramble,
  required FindTheEvidencePack evidence,
  List<DueVerse> due = const [],
}) {
  final seed = dailySeed(date);
  final whoRound = whoSessionForSeed(who, seed);
  DueVerse? dueFinish;
  for (final verse in due) {
    if (verse.finishId != null) {
      dueFinish = verse;
      break;
    }
  }
  DueVerse? dueScramble;
  for (final verse in due) {
    if (verse.scrambleId != null && verse.verseId != dueFinish?.verseId) {
      dueScramble = verse;
      break;
    }
  }
  final steps = [
    _step(
      DailyKind.finish,
      dueFinish?.finishId ?? sessionForSeed(finish, seed).first.id,
      dueFinish == null ? 'Finish the Verse' : 'Finish the Verse · due for review',
    ),
    _step(DailyKind.who, whoRound[0].id, 'Who Am I?'),
    _step(
      DailyKind.scramble,
      dueScramble?.scrambleId ?? scrambleSessionForSeed(scramble, seed).first.id,
      dueScramble == null ? 'Verse Scramble' : 'Verse Scramble · due for review',
    ),
    _step(DailyKind.evidence, evidenceSessionForSeed(evidence, seed).first.id, 'Find the Evidence'),
    _step(DailyKind.who, whoRound[1].id, 'Who Am I?'),
  ];
  return DailyTrail(date: date, seed: seed, steps: steps, index: 0, completed: false);
}

DailyStep _step(DailyKind kind, String itemId, String title) {
  return DailyStep(kind: kind, itemId: itemId, title: title, done: false, correct: false, xpGranted: 0);
}

DailyTrail recordDailyStep(DailyTrail trail, {required bool correct, required int xpGranted}) {
  if (trail.completed || trail.current == null) return trail;
  if (xpGranted < 0) throw ArgumentError('XP cannot be negative');
  final steps = [...trail.steps];
  steps[trail.index] = steps[trail.index].copyWith(
    done: true,
    correct: correct,
    xpGranted: xpGranted,
  );
  final next = trail.index + 1;
  final completed = next >= steps.length;
  return trail.copyWith(steps: steps, index: completed ? trail.index : next, completed: completed);
}
