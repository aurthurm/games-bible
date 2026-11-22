import 'dart:io';

import 'package:bible_games/features/progress/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(configureDatabaseFactory);

  test('sqlite awards XP once and restores a checkpoint', () async {
    final directory = await Directory.systemTemp.createTemp('bible_games_xp');
    addTearDown(() => directory.deleteSync(recursive: true));
    final store = await SqliteProgressStore.openFile('${directory.path}/game.db');
    expect(await store.takeNextSeed(), 1);
    expect(await store.takeNextSeed(), 2);

    final first = await store.awardXp(questionId: 'gen-1-1-created', xp: 100, seed: 1, mode: 'practice');
    final duplicate = await store.awardXp(questionId: 'gen-1-1-created', xp: 100, seed: 1, mode: 'practice');
    final miss = await store.awardXp(questionId: 'psa-23-1', xp: 0, seed: 1, mode: 'practice');
    final later = await store.awardXp(questionId: 'psa-23-1', xp: 60, seed: 1, mode: 'practice');

    expect(first.granted, 100);
    expect(first.duplicate, isFalse);
    expect(duplicate.granted, 0);
    expect(duplicate.duplicate, isTrue);
    expect(duplicate.eventId, first.eventId);
    expect(miss.granted, 0);
    expect(miss.duplicate, isFalse);
    expect(later.granted, 60);
    expect(await store.totalXp(), 160);
    expect(await store.masteredCount(), 2);

    const checkpoint = SessionCheckpoint(
      seed: 1,
      exactMemory: false,
      questionIds: ['gen-1-1-created'],
      index: 0,
      hintUsed: true,
      responses: {0: 'created'},
      pending: null,
      sessionXp: 0,
      completed: false,
      rounds: [],
    );
    await store.saveCheckpoint(checkpoint);
    final reopened = await SqliteProgressStore.openFile('${directory.path}/game.db');
    final loaded = await reopened.loadCheckpoint();
    expect(loaded!.hintUsed, isTrue);
    expect(loaded.responses[0], 'created');
    expect(await reopened.totalXp(), 160);
    await reopened.clearCheckpoint();
    expect(await reopened.loadCheckpoint(), isNull);
  });
}
