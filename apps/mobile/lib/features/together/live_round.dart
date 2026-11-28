/// What a phone needs from GET /v1/rooms/:id and GET /v1/tournaments/:id.
///
/// Points follow services/api/src/scoring.ts: rule 2 pays 1000 when the round opens, falling
/// linearly to 500 at the deadline. Older rooms pay a flat 100. The server decides the real score.
const speedRule = 2;
const speedMaxPoints = 1000;
const flatPoints = 100;

/// Points a correct answer is worth after [elapsedMs] of a [limitMs] round.
int roomPoints(int rule, int elapsedMs, int limitMs) {
  if (rule < speedRule || limitMs <= 0) return flatPoints;
  final spent = (elapsedMs / limitMs).clamp(0.0, 1.0);
  return (speedMaxPoints * (1 - spent / 2)).round();
}

/// Counts down to the server's deadline. The server's clock may differ from the phone's,
/// so the gap between `serverTime` and the moment the reply arrived is applied to every reading.
class RoundClock {
  const RoundClock({required this.deadline, required this.roundSeconds, required this.offset});

  final DateTime deadline;
  final int roundSeconds;

  /// Server time minus phone time.
  final Duration offset;

  static RoundClock? from(RoomSnapshot room, DateTime receivedAt) {
    final deadline = room.deadlineAt;
    final server = room.serverTime;
    if (deadline == null || server == null || room.roundSeconds <= 0) return null;
    return RoundClock(deadline: deadline, roundSeconds: room.roundSeconds, offset: server.difference(receivedAt));
  }

  Duration remaining(DateTime now) {
    final left = deadline.difference(now.add(offset));
    return left.isNegative ? Duration.zero : left;
  }

  /// Whole seconds still on the clock, rounded up so the display reaches 0 only at the deadline.
  int secondsLeft(DateTime now) => (remaining(now).inMilliseconds / 1000).ceil();

  double fractionLeft(DateTime now) {
    final total = roundSeconds * 1000;
    return (remaining(now).inMilliseconds / total).clamp(0.0, 1.0);
  }

  /// What a correct answer would earn if sent now.
  int pointsNow(DateTime now, int rule) {
    final total = roundSeconds * 1000;
    return roomPoints(rule, total - remaining(now).inMilliseconds, total);
  }
}

class RoomQuestion {
  const RoomQuestion({required this.itemId, required this.prompt, required this.options});

  final String itemId;
  final String prompt;
  final List<String> options;
}

class RoomMember {
  const RoomMember({required this.playerId, required this.displayName, required this.host});

  final String playerId;
  final String displayName;
  final bool host;
}

class RoomTotal {
  const RoomTotal({required this.playerId, required this.points});

  final String playerId;
  final int points;
}

class RoomSnapshot {
  const RoomSnapshot({
    required this.roomId,
    required this.code,
    required this.status,
    required this.youAreHost,
    required this.rule,
    required this.maxPoints,
    required this.roundSeconds,
    required this.deadlineAt,
    required this.serverTime,
    required this.question,
    required this.answered,
    required this.revealed,
    required this.yourPoints,
    required this.yourCorrect,
    required this.totals,
    required this.roster,
    required this.reference,
  });

  final String roomId;
  final String code;
  final String status;
  final bool youAreHost;
  final int rule;
  final int maxPoints;
  final int roundSeconds;
  final DateTime? deadlineAt;
  final DateTime? serverTime;
  final RoomQuestion? question;
  final int answered;
  final bool revealed;
  final int? yourPoints;
  final bool? yourCorrect;
  final List<RoomTotal> totals;
  final List<RoomMember> roster;

  /// The reference the reveal gives for the open question, when it has been revealed.
  final String? reference;

  bool get playing => status == 'playing';
  bool get finished => status == 'finished';
  bool get open => playing && !revealed;
  bool get speed => rule >= speedRule;

  String nameOf(String playerId) {
    for (final member in roster) {
      if (member.playerId == playerId) return member.displayName;
    }
    return 'Player';
  }

  /// Totals with the leader first, ties sharing a rank.
  List<(int rank, String name, int points)> standings() {
    final sorted = [...totals]..sort((a, b) => b.points.compareTo(a.points));
    return [
      for (final total in sorted)
        (sorted.indexWhere((other) => other.points == total.points) + 1, nameOf(total.playerId), total.points),
    ];
  }

  static RoomSnapshot? parse(Map<String, Object?> json) {
    try {
      final question = json['question'];
      final scoring = json['scoring'] as Map<String, Object?>?;
      final yours = json['yourAnswer'];
      final reveal = json['reveal'];
      final totals = json['totals'];
      final evidence = reveal is Map ? reveal['evidence'] : null;
      return RoomSnapshot(
        roomId: json['roomId'] as String,
        code: json['code'] as String? ?? '',
        status: json['status'] as String,
        youAreHost: json['youAreHost'] as bool? ?? false,
        rule: scoring?['rule'] as int? ?? 1,
        maxPoints: scoring?['maxPoints'] as int? ?? flatPoints,
        roundSeconds: json['roundSeconds'] as int? ?? 0,
        deadlineAt: _time(json['deadlineAt']),
        serverTime: _time(json['serverTime']),
        question: question is Map
            ? RoomQuestion(
                itemId: question['itemId'] as String,
                prompt: question['prompt'] as String,
                options: [for (final option in question['options'] as List<Object?>? ?? const []) '$option'],
              )
            : null,
        answered: (json['answeredPlayerIds'] as List<Object?>? ?? const []).length,
        revealed: json['revealed'] as bool? ?? false,
        yourPoints: yours is Map ? yours['points'] as int? : null,
        yourCorrect: yours is Map ? yours['correct'] as bool? : null,
        totals: [
          if (totals is List)
            for (final entry in totals)
              if (entry is Map) RoomTotal(playerId: entry['playerId'] as String, points: entry['points'] as int),
        ],
        roster: [
          for (final entry in json['roster'] as List<Object?>? ?? const [])
            if (entry is Map && entry['state'] == 'joined')
              RoomMember(
                playerId: entry['playerId'] as String,
                displayName: entry['displayName'] as String,
                host: entry['host'] as bool? ?? false,
              ),
        ],
        reference: evidence is List && evidence.isNotEmpty && evidence.first is Map
            ? (evidence.first as Map)['reference'] as String?
            : null,
      );
    } catch (_) {
      return null;
    }
  }
}

DateTime? _time(Object? value) => value is String ? DateTime.tryParse(value) : null;

class TournamentStanding {
  const TournamentStanding({required this.rank, required this.displayName, required this.points});

  final int rank;
  final String displayName;
  final int points;
}

class TournamentView {
  const TournamentView({
    required this.id,
    required this.name,
    required this.code,
    required this.status,
    required this.roomId,
    required this.roomCode,
    required this.roster,
    required this.standings,
  });

  final String id;
  final String name;
  final String code;
  final String status;
  final String? roomId;
  final String? roomCode;
  final List<String> roster;

  /// Null until the tournament has finished.
  final List<TournamentStanding>? standings;

  bool get started => roomId != null;

  static TournamentView? parse(Map<String, Object?> json) {
    try {
      final standings = json['standings'];
      return TournamentView(
        id: json['tournamentId'] as String,
        name: json['name'] as String? ?? 'Tournament',
        code: json['code'] as String,
        status: json['status'] as String,
        roomId: json['roomId'] as String?,
        roomCode: json['roomCode'] as String?,
        roster: [
          for (final entry in json['roster'] as List<Object?>? ?? const [])
            if (entry is Map) entry['displayName'] as String,
        ],
        standings: standings is List
            ? [
                for (final entry in standings)
                  if (entry is Map)
                    TournamentStanding(
                      rank: entry['rank'] as int,
                      displayName: entry['displayName'] as String,
                      points: entry['points'] as int,
                    ),
              ]
            : null,
      );
    } catch (_) {
      return null;
    }
  }
}

class LeagueEntry {
  const LeagueEntry({required this.rank, required this.displayName, required this.xp, required this.you});

  final int rank;
  final String displayName;
  final int xp;
  final bool you;
}

class LeagueView {
  const LeagueView({
    required this.name,
    required this.week,
    required this.endsAt,
    required this.entries,
    required this.yourRank,
    required this.yourXp,
  });

  final String name;
  final String week;
  final DateTime? endsAt;
  final List<LeagueEntry> entries;
  final int? yourRank;
  final int? yourXp;

  bool get youListed => entries.any((entry) => entry.you);

  static LeagueView? parse(Map<String, Object?> json) {
    try {
      final you = json['you'];
      return LeagueView(
        name: json['name'] as String,
        week: json['week'] as String,
        endsAt: DateTime.tryParse(json['endsAt'] as String? ?? ''),
        entries: [
          for (final entry in json['entries'] as List<Object?>)
            if (entry is Map)
              LeagueEntry(
                rank: entry['rank'] as int,
                displayName: entry['displayName'] as String,
                xp: entry['xp'] as int,
                you: entry['you'] as bool? ?? false,
              ),
        ],
        yourRank: you is Map ? you['rank'] as int? : null,
        yourXp: you is Map ? you['xp'] as int? : null,
      );
    } catch (_) {
      return null;
    }
  }
}
