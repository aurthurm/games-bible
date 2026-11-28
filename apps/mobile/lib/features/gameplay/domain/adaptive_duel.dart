import 'dart:math';

import 'local_round.dart';

const duelRoundSize = 5;

/// A practice bot. Skill is the chance it answers a medium question; harder ones are less likely.
class DuelBot {
  const DuelBot({required this.name, required this.skill});

  final String name;
  final double skill;
}

const duelLevels = <int, String>{1: 'Easy', 2: 'Medium', 3: 'Hard'};

const duelBots = <int, DuelBot>{
  1: DuelBot(name: 'Practice bot (beginner)', skill: 0.55),
  2: DuelBot(name: 'Practice bot (steady)', skill: 0.7),
  3: DuelBot(name: 'Practice bot (sharp)', skill: 0.85),
};

class DuelState {
  const DuelState({required this.level, required this.bot});

  final int level;

  /// What the bot answers to each dealt question, fixed when the round is dealt.
  final List<bool> bot;

  Map<String, Object?> toJson() => {'level': level, 'bot': bot};

  factory DuelState.fromJson(Map<String, Object?> json) {
    return DuelState(
      level: json['level'] as int? ?? 2,
      bot: [for (final entry in json['bot'] as List<Object?>? ?? const []) entry as bool],
    );
  }

  int botScore(int answered) => bot.take(answered).where((right) => right).length;
}

/// The level of the next duel. A win moves up one, a loss moves down one, a tie stays.
int nextDuelLevel({required int level, required int player, required int bot}) {
  if (player > bot) return min(level + 1, 3);
  if (player < bot) return max(level - 1, 1);
  return level;
}

/// Items for one duel at [level]: that difficulty first, then the nearest ones, in a seeded order.
List<LocalItem> dealDuel(List<LocalItem> pool, int level, int seed) {
  final ranked = [...pool]
    ..sort((a, b) {
      final byLevel = (a.difficulty - level).abs().compareTo((b.difficulty - level).abs());
      return byLevel != 0 ? byLevel : a.id.compareTo(b.id);
    });
  final take = ranked.take(min(duelRoundSize, ranked.length)).toList();
  final random = Random(seed);
  for (var index = take.length - 1; index > 0; index--) {
    final swap = random.nextInt(index + 1);
    final held = take[index];
    take[index] = take[swap];
    take[swap] = held;
  }
  return take;
}

/// Whether the bot answers each question right. Fixed by the seed, so a saved duel replays the same.
List<bool> botAnswers(List<LocalItem> items, int level, int seed) {
  final bot = duelBots[level] ?? duelBots[2]!;
  final random = Random(seed * 31 + level);
  return [
    for (final item in items) random.nextDouble() < (bot.skill + (2 - item.difficulty) * 0.15).clamp(0.05, 0.95),
  ];
}
