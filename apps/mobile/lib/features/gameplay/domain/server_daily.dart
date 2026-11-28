import 'dart:convert';

import 'daily_five.dart';
import 'find_the_evidence.dart';
import 'finish_the_verse.dart';
import 'verse_scramble.dart';
import 'who_am_i.dart';

/// The shared daily puzzle from GET /v1/daily, and what the phone sends back.
class ServerDailyStep {
  const ServerDailyStep({required this.gameId, required this.itemId, required this.title});

  final String gameId;
  final String itemId;
  final String title;
}

class DailyResult {
  const DailyResult({
    required this.date,
    required this.score,
    required this.maxScore,
    required this.five,
    required this.solved,
    required this.mistakes,
    required this.grid,
    required this.submitted,
  });

  final String date;
  final int score;
  final int maxScore;
  final List<bool> five;
  final int solved;
  final int mistakes;
  final String grid;

  /// False while the result only exists on this phone.
  final bool submitted;

  Map<String, Object?> toJson() => {
    'date': date,
    'score': score,
    'maxScore': maxScore,
    'five': five,
    'solved': solved,
    'mistakes': mistakes,
    'grid': grid,
    'submitted': submitted,
  };

  String encode() => jsonEncode(toJson());

  static DailyResult? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = jsonDecode(raw) as Map<String, Object?>;
      return DailyResult(
        date: json['date'] as String,
        score: json['score'] as int,
        maxScore: json['maxScore'] as int,
        five: [for (final step in json['five'] as List<Object?>) step as bool],
        solved: json['solved'] as int,
        mistakes: json['mistakes'] as int,
        grid: json['grid'] as String,
        submitted: json['submitted'] as bool,
      );
    } catch (_) {
      return null;
    }
  }

  /// A POST /v1/daily/:date/result reply, or the `yours` field of GET /v1/daily.
  static DailyResult fromServer(Map<String, Object?> json, {String? date}) {
    final five = json['five'] as Map<String, Object?>;
    final connections = json['connections'] as Map<String, Object?>;
    return DailyResult(
      date: (json['date'] as String?) ?? date ?? '',
      score: json['score'] as int,
      maxScore: json['maxScore'] as int,
      five: [for (final step in five['steps'] as List<Object?>) step as bool],
      solved: connections['solved'] as int,
      mistakes: connections['mistakes'] as int,
      grid: json['grid'] as String,
      submitted: true,
    );
  }
}

class ServerDaily {
  const ServerDaily({
    required this.date,
    required this.steps,
    required this.boardId,
    required this.boardTitle,
    required this.boardWords,
    required this.yours,
  });

  final String date;
  final List<ServerDailyStep> steps;
  final String boardId;
  final String boardTitle;
  final List<String> boardWords;
  final DailyResult? yours;

  static ServerDaily? parse(Map<String, Object?> json) {
    try {
      final date = json['date'] as String;
      final five = json['five'] as Map<String, Object?>;
      final board = json['connections'] as Map<String, Object?>;
      final yours = json['yours'];
      return ServerDaily(
        date: date,
        steps: [
          for (final raw in five['steps'] as List<Object?>)
            ServerDailyStep(
              gameId: (raw as Map<String, Object?>)['gameId'] as String,
              itemId: raw['itemId'] as String,
              title: raw['title'] as String,
            ),
        ],
        boardId: board['id'] as String,
        boardTitle: board['title'] as String,
        boardWords: [for (final word in board['words'] as List<Object?>) word as String],
        yours: yours is Map<String, Object?> ? DailyResult.fromServer(yours, date: date) : null,
      );
    } catch (_) {
      return null;
    }
  }
}

/// The phone's UTC offset for the daily endpoints, which cannot be sent as an IANA name from Dart.
String tzOffsetQuery([Duration? offset]) => 'tzOffsetMinutes=${(offset ?? DateTime.now().timeZoneOffset).inMinutes}';

DailyKind? dailyKindForGame(String gameId) {
  return switch (gameId) {
    'g01-finish-the-verse' => DailyKind.finish,
    'g03-who-am-i' => DailyKind.who,
    'g11-verse-scramble' => DailyKind.scramble,
    'g28-find-the-evidence' => DailyKind.evidence,
    _ => null,
  };
}

/// Resolves every server step from the local packs. Null if any item or the board is missing here,
/// and the caller then deals the local daily instead.
DailyTrail? trailFromServer(
  ServerDaily daily, {
  required FinishTheVersePack finish,
  required WhoAmIPack who,
  required VerseScramblePack scramble,
  required FindTheEvidencePack evidence,
}) {
  final steps = <DailyStep>[];
  for (final step in daily.steps) {
    final kind = dailyKindForGame(step.gameId);
    if (kind == null) return null;
    final found = switch (kind) {
      DailyKind.finish => finish.tryById(step.itemId)?.withdrawn == false,
      DailyKind.who => who.tryById(step.itemId)?.withdrawn == false,
      DailyKind.scramble => scramble.tryById(step.itemId)?.withdrawn == false,
      DailyKind.evidence => evidence.tryById(step.itemId)?.withdrawn == false,
    };
    if (!found) return null;
    steps.add(DailyStep(kind: kind, itemId: step.itemId, title: step.title, done: false, correct: false, xpGranted: 0));
  }
  if (steps.length != 5) return null;
  return DailyTrail(
    date: daily.date,
    seed: dailySeed(daily.date),
    steps: steps,
    index: 0,
    completed: false,
    server: true,
  );
}

/// The trail for a day the player already finished elsewhere.
DailyTrail finishedTrail(DailyTrail trail, DailyResult result) {
  final steps = [
    for (var index = 0; index < trail.steps.length; index++)
      trail.steps[index].copyWith(done: true, correct: index < result.five.length && result.five[index]),
  ];
  return trail.copyWith(steps: steps, index: steps.length - 1, completed: true);
}
