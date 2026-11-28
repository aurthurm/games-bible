import 'local_round.dart';

const partyTurnSeconds = 60;
const partyTeamChoices = [2, 3, 4];

/// Stages in one Team Bible Relay chain: name the person, find the words, find the evidence.
const relayStages = 3;

/// These need other people holding the same phone. The home does not suggest them to one player.
const partyGameIds = {'charades', 'bible-taboo', 'draw-and-guess', 'team-relay'};

bool isPartyGame(LocalGame game) => const {'taboo', 'charades', 'draw', 'relay'}.contains(game.mechanic);

class LocalTeams {
  const LocalTeams({required this.count, required this.scores});

  /// Zero until the group has chosen how many teams play.
  const LocalTeams.pending() : count = 0, scores = const [];

  final int count;
  final List<int> scores;

  bool get ready => count > 0;

  LocalTeams scored(int team) {
    final next = [...scores];
    next[team] += 1;
    return LocalTeams(count: count, scores: next);
  }

  Map<String, Object?> toJson() => {'count': count, 'scores': scores};

  factory LocalTeams.fromJson(Map<String, Object?> json) {
    return LocalTeams(
      count: json['count'] as int? ?? 0,
      scores: [for (final entry in json['scores'] as List<Object?>? ?? const []) entry as int],
    );
  }
}

/// Which team holds the phone for item [index]. A relay gives each team a whole chain; the rest alternate.
int teamForTurn(LocalGame game, int index, int teams) {
  if (teams <= 0) return 0;
  return game.mechanic == 'relay' ? (index ~/ relayStages) % teams : index % teams;
}

/// The teammate position within a relay chain, from 1.
int relayStageOf(LocalItem item, int index) => item.raw['stage'] is int ? item.raw['stage'] as int : index % relayStages + 1;

/// A relay deals one chain per team, starting at the chain the seed names.
List<LocalItem> dealRelay(List<LocalItem> active, int teams, int seed) {
  final chains = active.length ~/ relayStages;
  if (chains == 0) return active;
  final first = ((seed.abs() - 1).clamp(0, 1 << 30) * teams) % chains;
  return [
    for (var chain = 0; chain < teams && chain < chains; chain++)
      ...active.sublist(((first + chain) % chains) * relayStages, ((first + chain) % chains) * relayStages + relayStages),
  ];
}

/// The winning teams, as zero-based indices. More than one is a tie.
List<int> leadingTeams(List<int> scores) {
  if (scores.isEmpty) return const [];
  final best = scores.reduce((a, b) => a > b ? a : b);
  return [for (var team = 0; team < scores.length; team++) if (scores[team] == best) team];
}

String teamName(int team) => 'Team ${team + 1}';

List<String> tabooWords(LocalItem item) {
  final raw = item.raw['taboo'];
  return raw is List ? [for (final word in raw) word as String] : const [];
}
