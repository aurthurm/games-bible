import 'package:bible_games/features/gameplay/domain/adaptive_duel.dart';
import 'package:bible_games/features/gameplay/domain/local_round.dart';
import 'package:flutter_test/flutter_test.dart';

LocalItem _item(String id, int difficulty) {
  return LocalItem(
    id: id,
    prompt: id,
    options: const ['a', 'b'],
    answer: 'a',
    aliases: const [],
    grid: const [],
    note: '',
    evidence: const [],
    withdrawn: false,
    difficulty: difficulty,
  );
}

void main() {
  final pool = [for (var level = 1; level <= 3; level++) for (var n = 0; n < 5; n++) _item('q$level$n', level)];

  test('the next level follows the result: a win up, a loss down, a tie stays', () {
    expect(nextDuelLevel(level: 2, player: 4, bot: 2), 3);
    expect(nextDuelLevel(level: 3, player: 5, bot: 0), 3);
    expect(nextDuelLevel(level: 2, player: 1, bot: 3), 1);
    expect(nextDuelLevel(level: 1, player: 0, bot: 5), 1);
    expect(nextDuelLevel(level: 2, player: 2, bot: 2), 2);
  });

  test('a duel deals the level asked for, from the pool, once each', () {
    for (final level in [1, 2, 3]) {
      final round = dealDuel(pool, level, 7);
      expect(round.length, duelRoundSize);
      expect(round.map((item) => item.id).toSet().length, duelRoundSize);
      expect(round.every((item) => item.difficulty == level), isTrue, reason: 'level $level');
    }
  });

  test('a thin pool is topped up from the nearest level', () {
    final thin = [_item('a', 1), _item('b', 2), _item('c', 2), _item('d', 3), _item('e', 3), _item('f', 3)];
    final round = dealDuel(thin, 1, 2);
    expect(round.length, duelRoundSize);
    expect(round.map((item) => item.id), contains('a'));
    expect(round.where((item) => item.difficulty == 3).length, lessThan(3));
  });

  test('the same seed deals the same duel and a bot that answers the same', () {
    final first = dealDuel(pool, 2, 9).map((item) => item.id).toList();
    expect(dealDuel(pool, 2, 9).map((item) => item.id), first);
    final items = dealDuel(pool, 2, 9);
    expect(botAnswers(items, 2, 9), botAnswers(items, 2, 9));
  });

  test('a harder question is missed more often by the same bot', () {
    var easyRight = 0;
    var hardRight = 0;
    for (var seed = 1; seed <= 400; seed++) {
      easyRight += botAnswers([_item('e', 1)], 2, seed).single ? 1 : 0;
      hardRight += botAnswers([_item('h', 3)], 2, seed).single ? 1 : 0;
    }
    expect(easyRight, greaterThan(hardRight + 60));
    expect(easyRight / 400, closeTo(0.85, 0.08));
    expect(hardRight / 400, closeTo(0.55, 0.08));
  });

  test('the duel state survives a save', () {
    final state = DuelState(level: 3, bot: const [true, false, true]);
    final back = DuelState.fromJson(state.toJson());
    expect(back.level, 3);
    expect(back.bot, [true, false, true]);
    expect(back.botScore(2), 1);
    expect(back.botScore(3), 2);
  });
}
