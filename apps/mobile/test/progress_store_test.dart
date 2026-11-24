import 'dart:io';

import 'package:bible_games/app/providers.dart';
import 'package:bible_games/features/progress/progress_screen.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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
    expect(await store.attempts(), isEmpty);
    expect(await store.cleanRecallCount(), 0);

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
    expect(await reopened.attempts(), isEmpty);
  });

  test('a version 3 database gains an attempt log without losing XP', () async {
    final directory = await Directory.systemTemp.createTemp('bible_games_v3');
    addTearDown(() => directory.deleteSync(recursive: true));
    final path = '${directory.path}/game.db';
    final created = await openDatabase(
      path,
      version: 3,
      onCreate: (db, version) async {
        for (final statement in schemaV1.split(';')) {
          final sql = statement.trim();
          if (sql.isNotEmpty) await db.execute(sql);
        }
        await db.execute(gameCheckpointSql);
        await db.execute(playsSql);
        await db.insert('meta', {'key': 'next_seed', 'value': '1'});
        await db.insert('xp_awards', {
          'question_id': 'gen-1-1-created',
          'xp': 100,
          'seed': 1,
          'mode': 'practice',
          'event_id': 'event-1',
          'awarded_at': '2026-11-22T00:00:00.000Z',
        });
      },
    );
    await created.close();

    var ticks = 0;
    final store = await SqliteProgressStore.openFile(
      path,
      now: () => DateTime.utc(2026, 11, 24, 0, ticks++),
    );
    expect(await store.totalXp(), 100);
    expect(await store.attempts(), isEmpty);
    await store.recordAttempt(
      questionId: 'psa-23-1',
      gameId: 'finish-the-verse',
      correct: false,
      hintUsed: false,
    );
    final reopened = await SqliteProgressStore.openFile(path);
    expect(await reopened.totalXp(), 100);
    final attempts = await reopened.attempts();
    expect(attempts.single.questionId, 'psa-23-1');
    expect(attempts.single.correct, isFalse);
    expect(attempts.single.hintUsed, isFalse);
    expect(attempts.single.attemptedAt, '2026-11-24T00:00:00.000Z');
    expect(await reopened.cleanRecallCount(), 0);
  });

  test('settled attempts stay out of the XP map in memory and sqlite', () async {
    Future<void> check(ProgressStore store) async {
      await store.recordAttempt(
        questionId: 'psa-23-1',
        gameId: 'verse-scramble',
        correct: false,
        hintUsed: false,
      );
      final hinted = await store.awardXp(questionId: 'psa-23-1', xp: 60, seed: 1, mode: 'practice');
      await store.recordAttempt(
        questionId: 'psa-23-1',
        gameId: 'verse-scramble',
        correct: true,
        hintUsed: true,
      );
      final clean = await store.awardXp(questionId: 'jhn-1-1', xp: 100, seed: 1, mode: 'practice');
      await store.recordAttempt(
        questionId: 'jhn-1-1',
        gameId: 'finish-the-verse',
        correct: true,
        hintUsed: false,
      );
      final again = await store.awardXp(questionId: 'jhn-1-1', xp: 100, seed: 2, mode: 'practice');
      await store.recordAttempt(
        questionId: 'jhn-1-1',
        gameId: 'finish-the-verse',
        correct: true,
        hintUsed: false,
      );

      expect(hinted.granted, 60);
      expect(hinted.duplicate, isFalse);
      expect(clean.granted, 100);
      expect(again.granted, 0);
      expect(again.duplicate, isTrue);
      expect(await store.totalXp(), 160);
      expect(await store.cleanRecallCount(), 1);
      final attempts = await store.attempts();
      expect(attempts, hasLength(4));
      expect(attempts.first.correct, isFalse);
      expect(attempts[1].hintUsed, isTrue);
      expect(attempts[1].cleanRecall, isFalse);
      expect(attempts[2].cleanRecall, isTrue);
      expect(attempts[3].cleanRecall, isTrue);
      expect(attempts.map((attempt) => attempt.questionId), [
        'psa-23-1',
        'psa-23-1',
        'jhn-1-1',
        'jhn-1-1',
      ]);
    }

    final memory = MemoryProgressStore();
    var ticks = 0;
    memory.clock = () => DateTime.utc(2026, 11, 24, 1, ticks++);
    await check(memory);
    expect((await memory.attempts()).first.attemptedAt, '2026-11-24T01:00:00.000Z');

    final directory = await Directory.systemTemp.createTemp('bible_games_attempts');
    addTearDown(() => directory.deleteSync(recursive: true));
    ticks = 0;
    final sqlite = await SqliteProgressStore.openFile(
      '${directory.path}/game.db',
      now: () => DateTime.utc(2026, 11, 24, 2, ticks++),
    );
    await check(sqlite);
    final reopened = await SqliteProgressStore.openFile('${directory.path}/game.db');
    expect(await reopened.totalXp(), 160);
    expect(await reopened.cleanRecallCount(), 1);
    expect(await reopened.attempts(), hasLength(4));
    expect((await reopened.attempts()).first.attemptedAt, '2026-11-24T02:00:00.000Z');
  });

  testWidgets('progress shows practice XP and clean recalls, not mastery', (tester) async {
    final store = MemoryProgressStore();
    await store.awardXp(questionId: 'gen-1-1', xp: 60, seed: 1, mode: 'practice');
    await store.recordAttempt(
      questionId: 'gen-1-1',
      gameId: 'finish-the-verse',
      correct: true,
      hintUsed: true,
    );
    await store.recordAttempt(
      questionId: 'jhn-1-1',
      gameId: 'finish-the-verse',
      correct: true,
      hintUsed: false,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [progressStoreProvider.overrideWithValue(store)],
        child: const MaterialApp(home: ProgressScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('total-xp')), findsOneWidget);
    expect(find.text('60'), findsOneWidget);
    expect(find.text('Practice XP on this device'), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('clean-recalls'))).data, '1');
    expect(find.text('Verses recalled cleanly'), findsOneWidget);
    expect(find.textContaining('mastery'), findsNothing);
    expect(find.textContaining('Mastery'), findsNothing);
    expect(find.textContaining('records nothing'), findsNothing);
  });
}
