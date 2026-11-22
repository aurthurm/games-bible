import 'dart:io';

import 'package:bible_games/features/gameplay/domain/connections.dart';
import 'package:bible_games/features/gameplay/application/connections_session.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final pack = ConnectionsPack.fromJsonString(File('assets/packs/bible_connections_v1.json').readAsStringSync());

  test('the same seed deals the same boards and skips a withdrawn board', () {
    final first = connectionsSessionForSeed(pack, 1);
    final again = connectionsSessionForSeed(pack, 1);
    expect(first.map((board) => board.id), again.map((board) => board.id));
    expect(first.every((board) => !board.withdrawn), isTrue);
    expect(first.map((board) => board.id), isNot(contains('connections-duplicate-kings')));
    expect(pack.explicitCategories, isTrue);
    expect(pack.independentReview, isFalse);
  });

  test('the bank is not the four groups in pack order', () {
    final board = pack.tryById('connections-names')!;
    final bank = shuffledWords(board, 1);
    expect(bank, isNot(board.words));
    expect(bank.toSet(), board.words.toSet());
  });

  test('a matching group scores 100 and a second success adds nothing', () async {
    final store = MemoryProgressStore();
    final session = ConnectionsSession(pack: pack, store: store);
    await session.startNew();
    final board = session.state.boards.firstWhere((item) => item.id == 'connections-names');
    session.state = session.state.copyWith(index: session.state.boards.indexOf(board));
    final group = board.groupById('rivers')!;
    for (final word in group.words) {
      session.selectWord(word);
      session.placeSelected(group.id);
    }
    await session.check();
    expect(session.state.solved, contains(group.id));
    expect(session.state.pending!.correctCount, 1);
    expect(await store.totalXp(), 100);

    final again = ConnectionsSession(pack: pack, store: store);
    await again.startNew();
    final nextBoard = again.state.boards.firstWhere((item) => item.id == 'connections-names');
    again.state = again.state.copyWith(index: again.state.boards.indexOf(nextBoard));
    for (final word in group.words) {
      again.selectWord(word);
      again.placeSelected(group.id);
    }
    await again.check();
    expect(again.state.pending!.xpGranted, 0);
    expect(await store.totalXp(), 100);
  });

  test('four words from two groups score 0 and can be tried again', () async {
    final store = MemoryProgressStore();
    final session = ConnectionsSession(pack: pack, store: store);
    await session.startNew();
    final board = session.state.boards.firstWhere((item) => item.id == 'connections-names');
    session.state = session.state.copyWith(index: session.state.boards.indexOf(board));
    final mixed = ['Pison', 'Gihon', 'Daniel', 'Noah'];
    for (final word in mixed) {
      session.selectWord(word);
      session.placeSelected('rivers');
    }
    await session.check();
    expect(session.state.pending!.correctCount, 0);
    expect(session.state.pending!.wrongCount, 1);
    expect(session.state.placement.containsValue('rivers'), isFalse);
    expect(await store.totalXp(), 0);
    await session.continueRound();
    for (final word in board.groupById('rivers')!.words) {
      session.selectWord(word);
      session.placeSelected('rivers');
    }
    await session.check();
    expect(session.state.solved, contains('rivers'));
    expect(await store.totalXp(), 100);
  });
}
