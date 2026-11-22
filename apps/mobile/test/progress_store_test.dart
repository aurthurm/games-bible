import 'dart:io';

import 'package:bible_games/features/progress/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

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

  test('a version 1 checkpoint survives and Who Am I? has its own seed', () async {
    final directory = await Directory.systemTemp.createTemp('bible_games_v1');
    addTearDown(() => directory.deleteSync(recursive: true));
    final path = '${directory.path}/game.db';
    const checkpoint = SessionCheckpoint(
      seed: 7,
      exactMemory: false,
      questionIds: ['gen-1-1-created'],
      index: 1,
      hintUsed: false,
      responses: {},
      pending: null,
      sessionXp: 40,
      completed: false,
      rounds: [],
    );
    final created = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        for (final statement in schemaV1.split(';')) {
          final sql = statement.trim();
          if (sql.isNotEmpty) await db.execute(sql);
        }
        await db.insert('meta', {'key': 'next_seed', 'value': '4'});
        await db.insert('checkpoint', {
          'id': 1,
          'payload': checkpoint.encode(),
          'updated_at': '2026-11-22T00:00:00.000Z',
        });
      },
    );
    await created.close();

    final store = await SqliteProgressStore.openFile(path);
    expect((await store.loadCheckpoint())!.seed, 7);
    expect(await store.takeNextSeed(), 4);
    expect(await store.takeNamedSeed('who-am-i'), 1);
    expect(await store.takeNextSeed(), 5);
    await store.saveGameCheckpoint('who-am-i', '{"phase":"playing"}');
    expect((await store.loadCheckpoint())!.questionIds, ['gen-1-1-created']);
    expect(await store.loadGameCheckpoint('who-am-i'), '{"phase":"playing"}');
  });

  test('a version 2 database gains a play log without losing its checkpoint', () async {
    final directory = await Directory.systemTemp.createTemp('bible_games_v2');
    addTearDown(() => directory.deleteSync(recursive: true));
    final path = '${directory.path}/game.db';
    final created = await openDatabase(
      path,
      version: 2,
      onCreate: (db, version) async {
        for (final statement in schemaV1.split(';')) {
          final sql = statement.trim();
          if (sql.isNotEmpty) await db.execute(sql);
        }
        await db.execute(gameCheckpointSql);
        await db.insert('meta', {'key': 'next_seed', 'value': '1'});
      },
    );
    await created.close();

    final store = await SqliteProgressStore.openFile(path);
    await store.recordPlay(gameId: 'who-am-i', xp: 80);
    final reopened = await SqliteProgressStore.openFile(path);
    final plays = await reopened.plays();
    expect(plays.single.gameId, 'who-am-i');
    expect(plays.single.xp, 80);
    expect(plays.single.playedAt, isNotEmpty);
  });
}
