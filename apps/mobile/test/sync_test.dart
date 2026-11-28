import 'dart:io';

import 'package:bible_games/features/gameplay/domain/fsrs.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:bible_games/features/sync/sync_service.dart';
import 'package:bible_games/features/together/room_api.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_api.dart';

MemoryProgressStore storeAt(DateTime start) {
  final store = MemoryProgressStore()..clock = () => start;
  store.meta['server_url'] = 'http://fake';
  return store;
}

void main() {
  setUpAll(configureDatabaseFactory);

  final start = DateTime.utc(2026, 11, 25, 9);

  test('XP, plays, the streak day and memory reviews are queued with unique event ids', () async {
    final store = storeAt(start);
    final award = await store.awardXp(questionId: 'q1', xp: 100, seed: 1, mode: 'practice');
    await store.awardXp(questionId: 'q1', xp: 100, seed: 1, mode: 'practice');
    await store.recordPlay(gameId: 'finish-the-verse', xp: 100);
    await store.recordPlay(gameId: 'finish-the-verse', xp: 0);
    await store.recordMemoryReview(verseId: 'kjv:JHN.3.16', rating: 3);

    final events = await store.pendingSyncEvents();
    expect(events.map((event) => event.payload['type']), ['xp', 'play', 'streak_day', 'play', 'memory_review']);
    expect(events.first.eventId, award.eventId);
    expect(events.first.payload['amount'], 100);
    expect(events[2].payload['day'], localDayKey(start));
    expect(events.last.payload['verseId'], 'kjv:JHN.3.16');
    expect(events.last.payload['rating'], 3);
    expect(events.map((event) => event.eventId).toSet().length, events.length);
    for (final event in events) {
      expect(RegExp(r'^[A-Za-z0-9_-]{8,80}$').hasMatch(event.eventId), isTrue);
    }
  });

  test('the queue keeps only the newest events', () async {
    final store = storeAt(start);
    for (var index = 0; index < syncQueueLimit + 20; index++) {
      await store.recordMemoryReview(verseId: 'v$index', rating: 3);
    }
    final all = await store.pendingSyncEvents(limit: syncQueueLimit + 50);
    expect(all.length, syncQueueLimit);
    expect(all.first.payload['verseId'], 'v20');
  });

  test('a flush sends the queue in order and clears what the server answered', () async {
    final store = storeAt(start);
    await store.recordPlay(gameId: 'who-am-i', xp: 0);
    await store.recordMemoryReview(verseId: 'v1', rating: 1);
    final sent = <Map<String, Object?>>[];
    final tokens = <String?>[];
    final service = SyncService(
      store,
      make: (url) => FakeApi((method, path, body, token) {
        expect(path, '/v1/sync/events');
        tokens.add(token);
        for (final event in body!['events'] as List<Object?>) {
          sent.add(event as Map<String, Object?>);
        }
        return {'applied': sent.length};
      }, guestToken: 'tok-1'),
    );
    addTearDown(service.dispose);

    final report = await service.flush();
    expect(report.sent, 3);
    expect(sent.map((event) => event['type']), ['play', 'streak_day', 'memory_review']);
    expect(tokens.single, 'tok-1');
    expect(await store.pendingSyncEvents(), isEmpty);
    expect((await service.flush()).sent, 0);
  });

  test('offline keeps the events and a later flush sends each one once', () async {
    final store = storeAt(start);
    await store.recordMemoryReview(verseId: 'v1', rating: 3);
    var online = false;
    final eventIds = <String>[];
    final service = SyncService(
      store,
      make: (url) => FakeApi((method, path, body, token) {
        if (!online) throw RoomApiException('The room server could not be reached.');
        eventIds.addAll([for (final event in body!['events'] as List<Object?>) (event as Map)['eventId'] as String]);
        return {'applied': 1};
      }, guestToken: 'tok'),
    );
    addTearDown(service.dispose);

    final first = await service.flush();
    expect(first.offline, isTrue);
    expect(first.remaining, 1);
    expect((await store.pendingSyncEvents()).length, 1);
    online = true;
    expect((await service.flush()).sent, 1);
    expect(eventIds.length, 1);
    expect(await store.pendingSyncEvents(), isEmpty);
  });

  test('a rejected token is renewed once and a refused batch is dropped', () async {
    final store = storeAt(start);
    store.meta['server_token'] = 'old';
    await store.recordMemoryReview(verseId: 'v1', rating: 3);
    final seen = <String?>[];
    final service = SyncService(
      store,
      make: (url) => FakeApi((method, path, body, token) {
        seen.add(token);
        if (token == 'old') throw RoomApiException('Sign in again.', statusCode: 401);
        return {'applied': 1};
      }, guestToken: 'fresh'),
    );
    addTearDown(service.dispose);
    expect((await service.flush()).sent, 1);
    expect(seen, ['old', 'fresh']);
    expect(store.meta['server_token'], 'fresh');

    await store.recordMemoryReview(verseId: 'v2', rating: 3);
    final bad = SyncService(
      store,
      make: (url) => FakeApi((method, path, body, token) => throw RoomApiException('Bad events.', statusCode: 400)),
    );
    addTearDown(bad.dispose);
    await bad.flush();
    expect(await store.pendingSyncEvents(), isEmpty);
  });

  test('without a server address nothing is sent and nothing blocks', () async {
    final store = MemoryProgressStore()..clock = () => start;
    await store.recordPlay(gameId: 'who-am-i', xp: 0);
    final service = SyncService(store, make: (url) => throw StateError('no call expected'));
    addTearDown(service.dispose);
    final report = await service.flush();
    expect(report.offline, isTrue);
    expect((await store.pendingSyncEvents()).length, 2);
  });

  test('sqlite keeps verse memory and the sync queue across reopen', () async {
    final directory = await Directory.systemTemp.createTemp('bible_games_sync');
    addTearDown(() => directory.deleteSync(recursive: true));
    final path = '${directory.path}/sync.db';
    final store = await SqliteProgressStore.openFile(path, now: () => start);
    var queued = 0;
    store.onSyncQueued = () => queued += 1;
    final first = await store.recordMemoryReview(verseId: 'v1', rating: 3);
    await store.awardXp(questionId: 'q1', xp: 60, seed: 1, mode: 'practice');
    await store.recordPlay(gameId: 'verse-scramble', xp: 60);
    expect(queued, 3);

    final reopened = await SqliteProgressStore.openFile(path, now: () => start.add(const Duration(days: 4)));
    final cards = await reopened.memoryCards();
    expect(cards.keys, ['v1']);
    expect(cards['v1']!.stability, first.stability);
    expect(cards['v1']!.reps, 1);
    final second = await reopened.recordMemoryReview(verseId: 'v1', rating: 3);
    expect(second.reps, 2);
    expect(second.stability > first.stability, isTrue);
    expect(second.lastReview - first.lastReview, 4 * fsrsDayMs);

    final events = await reopened.pendingSyncEvents();
    expect(events.map((event) => event.payload['type']), [
      'memory_review',
      'xp',
      'play',
      'streak_day',
      'memory_review',
    ]);
    await reopened.removeSyncEvents([events.first.eventId, events[1].eventId]);
    expect((await reopened.pendingSyncEvents()).length, 3);
  });
}
