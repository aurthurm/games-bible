import 'package:bible_games/features/gameplay/domain/local_round.dart';
import 'package:bible_games/features/gameplay/domain/party.dart';
import 'package:flutter_test/flutter_test.dart';

LocalItem _item(String id, {int? stage}) {
  return LocalItem(
    id: id,
    prompt: id,
    options: const [],
    answer: '',
    aliases: const [],
    grid: const [],
    note: '',
    evidence: const [],
    withdrawn: false,
    raw: {'stage': ?stage},
  );
}

LocalGame _game(String mechanic, List<LocalItem> items) {
  return LocalGame(id: mechanic, title: mechanic, kind: LocalKind.choose, roundSize: 6, items: items, mechanic: mechanic);
}

void main() {
  final chains = [for (var chain = 0; chain < 4; chain++) for (var stage = 1; stage <= 3; stage++) _item('c$chain-$stage', stage: stage)];

  test('turns alternate between teams, and a relay keeps a team for its whole chain', () {
    final taboo = _game('taboo', chains);
    expect([for (var index = 0; index < 5; index++) teamForTurn(taboo, index, 2)], [0, 1, 0, 1, 0]);
    expect([for (var index = 0; index < 3; index++) teamForTurn(taboo, index, 3)], [0, 1, 2]);
    final relay = _game('relay', chains);
    expect([for (var index = 0; index < 9; index++) teamForTurn(relay, index, 2)], [0, 0, 0, 1, 1, 1, 0, 0, 0]);
    expect(teamForTurn(relay, 4, 0), 0);
  });

  test('a relay deals one whole chain to each team and rotates by seed', () {
    final first = dealRelay(chains, 2, 1);
    expect(first.map((item) => item.id), ['c0-1', 'c0-2', 'c0-3', 'c1-1', 'c1-2', 'c1-3']);
    final second = dealRelay(chains, 2, 2);
    expect(second.map((item) => item.id), ['c2-1', 'c2-2', 'c2-3', 'c3-1', 'c3-2', 'c3-3']);
    final three = dealRelay(chains, 3, 1);
    expect(three.length, 9);
    expect(dealRelay(chains, 4, 1).length, 12);
  });

  test('scores add one at a time and the leaders are named', () {
    var teams = const LocalTeams(count: 3, scores: [0, 0, 0]);
    teams = teams.scored(1).scored(1).scored(2);
    expect(teams.scores, [0, 2, 1]);
    expect(leadingTeams(teams.scores), [1]);
    expect(leadingTeams([2, 1, 2]), [0, 2]);
    expect(leadingTeams(const []), isEmpty);
    expect(const LocalTeams.pending().ready, isFalse);
    expect(LocalTeams.fromJson(teams.toJson()).scores, [0, 2, 1]);
  });

  test('the stage comes from the item when the pack gives it', () {
    expect(relayStageOf(_item('x', stage: 2), 0), 2);
    expect(relayStageOf(_item('y'), 4), 2);
  });
}
