import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' show databaseFactoryFfi, sqfliteFfiInit;

import '../gameplay/domain/fsrs.dart';

/// Practice XP decision shared by the memory and SQLite stores.
class XpDecision {
  const XpDecision({required this.granted, required this.duplicate, required this.eventId});

  final int granted;
  final bool duplicate;
  final String eventId;
}

/// One settled play, kept so the home can suggest a next game.
/// This is not an XP award. Scoring still goes through [decideXp].
class PlayRecord {
  const PlayRecord({required this.gameId, required this.xp, required this.playedAt});

  final String gameId;
  final int xp;
  final String playedAt;
}

/// Consecutive local days with at least one settled play.
class StreakSummary {
  const StreakSummary({required this.current, required this.best, required this.playedToday});

  static const none = StreakSummary(current: 0, best: 0, playedToday: false);

  final int current;
  final int best;
  final bool playedToday;
}

/// A streak stays alive until the end of the day after the last play.
StreakSummary dailyStreak(Iterable<PlayRecord> plays, DateTime now) {
  final days = <int>{};
  for (final play in plays) {
    final parsed = DateTime.tryParse(play.playedAt);
    if (parsed != null) days.add(_dayNumber(parsed.toLocal()));
  }
  if (days.isEmpty) return StreakSummary.none;
  final today = _dayNumber(now);
  var cursor = days.contains(today) ? today : today - 1;
  var current = 0;
  while (days.contains(cursor)) {
    current += 1;
    cursor -= 1;
  }
  final ordered = days.toList()..sort();
  var best = 1;
  var run = 1;
  for (var index = 1; index < ordered.length; index++) {
    run = ordered[index] == ordered[index - 1] + 1 ? run + 1 : 1;
    if (run > best) best = run;
  }
  return StreakSummary(current: current, best: best, playedToday: days.contains(today));
}

int _dayNumber(DateTime local) =>
    DateTime.utc(local.year, local.month, local.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;

/// One settled answer, kept apart from the XP award map.
///
/// A miss is stored with [correct] false. It grants no XP and does not
/// stop a later correct answer from earning XP once.
class SettledAttempt {
  const SettledAttempt({
    required this.questionId,
    required this.gameId,
    required this.correct,
    required this.hintUsed,
    required this.attemptedAt,
  });

  final String questionId;
  final String gameId;
  final bool correct;
  final bool hintUsed;
  final String attemptedAt;

  /// Correct, and the player did not use a hint.
  bool get cleanRecall => correct && !hintUsed;
}

/// Distinct questions with at least one [SettledAttempt.cleanRecall].
/// A later miss does not remove a question that was already recalled cleanly.
int countCleanRecalls(Iterable<SettledAttempt> attempts) {
  final recalled = <String>{};
  for (final attempt in attempts) {
    if (attempt.cleanRecall) recalled.add(attempt.questionId);
  }
  return recalled.length;
}

/// One progress event waiting to be sent to /v1/sync/events.
class SyncEvent {
  const SyncEvent({required this.eventId, required this.payload});

  final String eventId;
  final Map<String, Object?> payload;
}

/// The queue keeps the newest events. The server refuses events older than 30 days anyway.
const syncQueueLimit = 1000;
const syncStreakMetaKey = 'sync:streak_day';

Map<String, Object?> syncPayload(String eventId, String type, DateTime at, Map<String, Object?> fields) {
  return {'eventId': eventId, 'type': type, 'at': at.toUtc().toIso8601String(), ...fields};
}

String localDayKey(DateTime at) {
  final local = at.toLocal();
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  return '${local.year}-$month-$day';
}

XpDecision decideXp({
  required bool alreadyAwarded,
  required int proposed,
  required String existingEventId,
  required String newEventId,
}) {
  if (proposed < 0) {
    throw ArgumentError('XP cannot be negative');
  }
  if (alreadyAwarded) {
    return XpDecision(granted: 0, duplicate: true, eventId: existingEventId);
  }
  return XpDecision(granted: proposed, duplicate: false, eventId: newEventId);
}

class AttemptOutcome {
  const AttemptOutcome({
    required this.questionId,
    required this.correct,
    required this.xpEarned,
    required this.xpGranted,
    required this.duplicate,
  });

  final String questionId;
  final bool correct;
  final int xpEarned;
  final int xpGranted;
  final bool duplicate;

  Map<String, Object?> toJson() => {
    'questionId': questionId,
    'correct': correct,
    'xpEarned': xpEarned,
    'xpGranted': xpGranted,
    'duplicate': duplicate,
  };

  factory AttemptOutcome.fromJson(Map<String, Object?> json) {
    return AttemptOutcome(
      questionId: json['questionId'] as String,
      correct: json['correct'] as bool,
      xpEarned: json['xpEarned'] as int,
      xpGranted: json['xpGranted'] as int,
      duplicate: json['duplicate'] as bool,
    );
  }
}

class RoundResult {
  const RoundResult({
    required this.questionId,
    required this.reference,
    required this.correct,
    required this.xpGranted,
    required this.duplicate,
    this.hintUsed = false,
  });

  final String questionId;
  final String reference;
  final bool correct;
  final int xpGranted;
  final bool duplicate;
  final bool hintUsed;

  bool get cleanRecall => correct && !hintUsed;

  Map<String, Object?> toJson() => {
    'questionId': questionId,
    'reference': reference,
    'correct': correct,
    'xpGranted': xpGranted,
    'duplicate': duplicate,
    'hintUsed': hintUsed,
  };

  factory RoundResult.fromJson(Map<String, Object?> json) {
    return RoundResult(
      questionId: json['questionId'] as String,
      reference: json['reference'] as String,
      correct: json['correct'] as bool,
      xpGranted: json['xpGranted'] as int,
      duplicate: json['duplicate'] as bool,
      hintUsed: json['hintUsed'] as bool? ?? false,
    );
  }
}

class SessionCheckpoint {
  const SessionCheckpoint({
    required this.seed,
    required this.exactMemory,
    required this.questionIds,
    required this.index,
    required this.hintUsed,
    required this.responses,
    required this.pending,
    required this.sessionXp,
    required this.completed,
    required this.rounds,
    this.book,
  });

  final int seed;
  final bool exactMemory;
  final List<String> questionIds;
  final int index;
  final bool hintUsed;
  final Map<int, String> responses;
  final AttemptOutcome? pending;
  final int sessionXp;
  final bool completed;
  final List<RoundResult> rounds;
  final String? book;

  Map<String, Object?> toJson() => {
    'seed': seed,
    'exactMemory': exactMemory,
    'questionIds': questionIds,
    'index': index,
    'hintUsed': hintUsed,
    'responses': {for (final entry in responses.entries) '${entry.key}': entry.value},
    'pending': pending?.toJson(),
    'sessionXp': sessionXp,
    'completed': completed,
    'rounds': [for (final round in rounds) round.toJson()],
    'book': book,
  };

  factory SessionCheckpoint.fromJson(Map<String, Object?> json) {
    final rawResponses = json['responses'] as Map<String, Object?>? ?? {};
    final pending = json['pending'];
    return SessionCheckpoint(
      seed: json['seed'] as int,
      exactMemory: json['exactMemory'] as bool,
      questionIds: [for (final id in json['questionIds'] as List<Object?>) id as String],
      index: json['index'] as int,
      hintUsed: json['hintUsed'] as bool,
      responses: {for (final entry in rawResponses.entries) int.parse(entry.key): entry.value as String},
      pending: pending is Map<String, Object?> ? AttemptOutcome.fromJson(pending) : null,
      sessionXp: json['sessionXp'] as int,
      completed: json['completed'] as bool,
      rounds: [
        for (final round in json['rounds'] as List<Object?>) RoundResult.fromJson(round as Map<String, Object?>),
      ],
      book: json['book'] as String?,
    );
  }

  String encode() => jsonEncode(toJson());

  factory SessionCheckpoint.decode(String raw) {
    return SessionCheckpoint.fromJson(jsonDecode(raw) as Map<String, Object?>);
  }
}

abstract class ProgressStore {
  Future<int> takeNextSeed();
  Future<int> takeNamedSeed(String name);
  Future<void> saveCheckpoint(SessionCheckpoint checkpoint);
  Future<SessionCheckpoint?> loadCheckpoint();
  Future<void> clearCheckpoint();
  Future<void> saveGameCheckpoint(String gameId, String payload);
  Future<String?> loadGameCheckpoint(String gameId);
  Future<void> clearGameCheckpoint(String gameId);
  Future<XpDecision> awardXp({required String questionId, required int xp, required int seed, required String mode});
  Future<void> recordAttempt({
    required String questionId,
    required String gameId,
    required bool correct,
    required bool hintUsed,
  });
  Future<List<SettledAttempt>> attempts();
  Future<int> cleanRecallCount();
  Future<void> recordPlay({required String gameId, required int xp});
  Future<List<PlayRecord>> plays();
  Future<int> totalXp();
  Future<String?> readMeta(String key);
  Future<void> writeMeta(String key, String value);

  /// Updates the FSRS state for one verse and queues a memory_review event.
  Future<FsrsCard> recordMemoryReview({required String verseId, required int rating});
  Future<Map<String, FsrsCard>> memoryCards();
  Future<List<SyncEvent>> pendingSyncEvents({int limit = 100});
  Future<void> removeSyncEvents(Iterable<String> eventIds);

  /// Called after an event is queued, so a sync can be scheduled. Never awaited.
  set onSyncQueued(void Function()? listener);
}

class MemoryProgressStore implements ProgressStore {
  MemoryProgressStore({this.seed = 1});

  int seed;
  SessionCheckpoint? checkpoint;
  final Map<String, int> namedSeeds = {};
  final Map<String, String> gameCheckpoints = {};
  final Map<String, _Award> _awards = {};
  final List<SettledAttempt> attemptLog = [];
  final List<PlayRecord> playLog = [];
  final Map<String, String> meta = {};
  final Map<String, FsrsCard> memory = {};
  final List<SyncEvent> syncQueue = [];
  void Function()? _onQueued;
  DateTime Function()? clock;

  DateTime _now() => (clock ?? DateTime.now)();

  @override
  set onSyncQueued(void Function()? listener) => _onQueued = listener;

  void _enqueue(Map<String, Object?> payload) {
    syncQueue.add(SyncEvent(eventId: payload['eventId'] as String, payload: payload));
    if (syncQueue.length > syncQueueLimit) syncQueue.removeRange(0, syncQueue.length - syncQueueLimit);
    _onQueued?.call();
  }

  @override
  Future<FsrsCard> recordMemoryReview({required String verseId, required int rating}) async {
    final now = _now();
    final next = fsrsReview(memory[verseId], rating, now.millisecondsSinceEpoch);
    memory[verseId] = next;
    _enqueue(syncPayload(newLocalId(), 'memory_review', now, {'verseId': verseId, 'rating': rating}));
    return next;
  }

  @override
  Future<Map<String, FsrsCard>> memoryCards() async => Map.unmodifiable(memory);

  @override
  Future<List<SyncEvent>> pendingSyncEvents({int limit = 100}) async => syncQueue.take(limit).toList();

  @override
  Future<void> removeSyncEvents(Iterable<String> eventIds) async {
    final gone = eventIds.toSet();
    syncQueue.removeWhere((event) => gone.contains(event.eventId));
  }

  @override
  Future<int> takeNextSeed() async {
    final current = seed;
    seed += 1;
    return current;
  }

  @override
  Future<int> takeNamedSeed(String name) async {
    final current = namedSeeds[name] ?? 1;
    namedSeeds[name] = current + 1;
    return current;
  }

  @override
  Future<void> saveCheckpoint(SessionCheckpoint checkpoint) async {
    this.checkpoint = checkpoint;
  }

  @override
  Future<SessionCheckpoint?> loadCheckpoint() async => checkpoint;

  @override
  Future<void> clearCheckpoint() async {
    checkpoint = null;
  }

  @override
  Future<void> saveGameCheckpoint(String gameId, String payload) async {
    gameCheckpoints[gameId] = payload;
  }

  @override
  Future<String?> loadGameCheckpoint(String gameId) async => gameCheckpoints[gameId];

  @override
  Future<void> clearGameCheckpoint(String gameId) async {
    gameCheckpoints.remove(gameId);
  }

  @override
  Future<XpDecision> awardXp({
    required String questionId,
    required int xp,
    required int seed,
    required String mode,
  }) async {
    final existing = _awards[questionId];
    final decision = decideXp(
      alreadyAwarded: existing != null,
      proposed: xp,
      existingEventId: existing?.eventId ?? '',
      newEventId: newLocalId(),
    );
    if (!decision.duplicate && decision.granted > 0) {
      _awards[questionId] = _Award(decision.granted, decision.eventId);
      _enqueue(syncPayload(decision.eventId, 'xp', _now(), {'amount': decision.granted}));
    }
    return decision;
  }

  @override
  Future<void> recordAttempt({
    required String questionId,
    required String gameId,
    required bool correct,
    required bool hintUsed,
  }) async {
    if (questionId.trim().isEmpty) throw ArgumentError('An attempt needs a question');
    if (gameId.trim().isEmpty) throw ArgumentError('An attempt needs a game');
    attemptLog.add(
      SettledAttempt(
        questionId: questionId,
        gameId: gameId,
        correct: correct,
        hintUsed: hintUsed,
        attemptedAt: (clock ?? DateTime.now)().toUtc().toIso8601String(),
      ),
    );
  }

  @override
  Future<List<SettledAttempt>> attempts() async => List.unmodifiable(attemptLog);

  @override
  Future<int> cleanRecallCount() async => countCleanRecalls(attemptLog);

  @override
  Future<void> recordPlay({required String gameId, required int xp}) async {
    if (xp < 0) throw ArgumentError('XP cannot be negative');
    if (gameId.trim().isEmpty) throw ArgumentError('A play needs a game');
    final now = _now();
    playLog.add(PlayRecord(gameId: gameId, xp: xp, playedAt: now.toUtc().toIso8601String()));
    _enqueue(syncPayload(newLocalId(), 'play', now, {'gameId': gameId}));
    final day = localDayKey(now);
    if (meta[syncStreakMetaKey] != day) {
      meta[syncStreakMetaKey] = day;
      _enqueue(syncPayload(newLocalId(), 'streak_day', now, {'day': day}));
    }
  }

  @override
  Future<List<PlayRecord>> plays() async => List.unmodifiable(playLog);

  @override
  Future<int> totalXp() async {
    var total = 0;
    for (final award in _awards.values) {
      total += award.xp;
    }
    return total;
  }

  @override
  Future<String?> readMeta(String key) async => meta[key];

  @override
  Future<void> writeMeta(String key, String value) async {
    meta[key] = value;
  }
}

class _Award {
  const _Award(this.xp, this.eventId);
  final int xp;
  final String eventId;
}

const gameCheckpointSql = '''
CREATE TABLE IF NOT EXISTS game_checkpoint (
  game_id TEXT PRIMARY KEY,
  payload TEXT NOT NULL,
  updated_at TEXT NOT NULL
);
''';

const playsSql = '''
CREATE TABLE IF NOT EXISTS plays (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  game_id TEXT NOT NULL,
  xp INTEGER NOT NULL CHECK (xp >= 0),
  played_at TEXT NOT NULL
);
''';

const attemptsSql = '''
CREATE TABLE IF NOT EXISTS attempts (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  question_id TEXT NOT NULL,
  game_id TEXT NOT NULL,
  correct INTEGER NOT NULL CHECK (correct IN (0, 1)),
  hint_used INTEGER NOT NULL CHECK (hint_used IN (0, 1)),
  attempted_at TEXT NOT NULL
);
''';

const memoryStateSql = '''
CREATE TABLE IF NOT EXISTS memory_state (
  verse_id TEXT PRIMARY KEY,
  stability REAL NOT NULL,
  difficulty REAL NOT NULL,
  reps INTEGER NOT NULL,
  lapses INTEGER NOT NULL,
  last_review INTEGER NOT NULL,
  due INTEGER NOT NULL
);
''';

const syncQueueSql = '''
CREATE TABLE IF NOT EXISTS sync_queue (
  seq INTEGER PRIMARY KEY AUTOINCREMENT,
  event_id TEXT NOT NULL UNIQUE,
  payload TEXT NOT NULL,
  created_at TEXT NOT NULL
);
''';

const schemaV1 = '''
CREATE TABLE meta (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL
);
CREATE TABLE xp_awards (
  question_id TEXT PRIMARY KEY,
  xp INTEGER NOT NULL CHECK (xp >= 0),
  seed INTEGER NOT NULL,
  mode TEXT NOT NULL,
  event_id TEXT NOT NULL UNIQUE,
  awarded_at TEXT NOT NULL
);
CREATE TABLE checkpoint (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  payload TEXT NOT NULL,
  updated_at TEXT NOT NULL
);
''';

void configureDatabaseFactory() {
  if (Platform.isAndroid || Platform.isIOS) return;
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
}

class SqliteProgressStore implements ProgressStore {
  SqliteProgressStore(this._db, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  final Database _db;
  final DateTime Function() _now;
  void Function()? _onQueued;

  @override
  set onSyncQueued(void Function()? listener) => _onQueued = listener;

  Future<void> _enqueue(DatabaseExecutor db, Map<String, Object?> payload) async {
    await db.insert('sync_queue', {
      'event_id': payload['eventId'],
      'payload': jsonEncode(payload),
      'created_at': _now().toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    await db.rawDelete('DELETE FROM sync_queue WHERE seq <= (SELECT MAX(seq) FROM sync_queue) - ?', [syncQueueLimit]);
  }

  @override
  Future<FsrsCard> recordMemoryReview({required String verseId, required int rating}) async {
    final now = _now();
    final next = await _db.transaction((txn) async {
      final rows = await txn.query('memory_state', where: 'verse_id = ?', whereArgs: [verseId]);
      final prior = rows.isEmpty ? null : _cardFrom(rows.single);
      final card = fsrsReview(prior, rating, now.millisecondsSinceEpoch);
      await txn.insert('memory_state', {
        'verse_id': verseId,
        ..._cardColumns(card),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      await _enqueue(txn, syncPayload(newLocalId(), 'memory_review', now, {'verseId': verseId, 'rating': rating}));
      return card;
    });
    _onQueued?.call();
    return next;
  }

  @override
  Future<Map<String, FsrsCard>> memoryCards() async {
    final rows = await _db.query('memory_state');
    return {for (final row in rows) row['verse_id'] as String: _cardFrom(row)};
  }

  @override
  Future<List<SyncEvent>> pendingSyncEvents({int limit = 100}) async {
    final rows = await _db.query('sync_queue', orderBy: 'seq ASC', limit: limit);
    return [
      for (final row in rows)
        SyncEvent(
          eventId: row['event_id'] as String,
          payload: (jsonDecode(row['payload'] as String) as Map).map((key, value) => MapEntry('$key', value)),
        ),
    ];
  }

  @override
  Future<void> removeSyncEvents(Iterable<String> eventIds) async {
    final ids = eventIds.toList();
    if (ids.isEmpty) return;
    await _db.delete('sync_queue', where: 'event_id IN (${List.filled(ids.length, '?').join(',')})', whereArgs: ids);
  }

  static Future<SqliteProgressStore> openDefault() async {
    final directory = await getApplicationDocumentsDirectory();
    return openFile(p.join(directory.path, 'bible_games.db'));
  }

  static Future<SqliteProgressStore> openFile(String path, {DateTime Function()? now}) async {
    final db = await openDatabase(
      path,
      version: 5,
      onCreate: (db, version) async {
        await db.execute('PRAGMA foreign_keys = ON');
        for (final statement in schemaV1.split(';')) {
          final sql = statement.trim();
          if (sql.isNotEmpty) await db.execute(sql);
        }
        await db.execute(gameCheckpointSql);
        await db.execute(playsSql);
        await db.execute(attemptsSql);
        await db.execute(memoryStateSql);
        await db.execute(syncQueueSql);
        await db.insert('meta', {'key': 'next_seed', 'value': '1'});
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await db.execute(gameCheckpointSql);
        if (oldVersion < 3) await db.execute(playsSql);
        if (oldVersion < 4) await db.execute(attemptsSql);
        if (oldVersion < 5) {
          await db.execute(memoryStateSql);
          await db.execute(syncQueueSql);
        }
      },
    );
    return SqliteProgressStore(db, now: now);
  }

  @override
  Future<int> takeNextSeed() async {
    return _db.transaction((txn) async {
      final rows = await txn.query('meta', where: 'key = ?', whereArgs: ['next_seed']);
      final current = int.parse(rows.single['value'] as String);
      await txn.update('meta', {'value': '${current + 1}'}, where: 'key = ?', whereArgs: ['next_seed']);
      return current;
    });
  }

  @override
  Future<void> saveCheckpoint(SessionCheckpoint checkpoint) async {
    await _db.insert('checkpoint', {
      'id': 1,
      'payload': checkpoint.encode(),
      'updated_at': _now().toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<SessionCheckpoint?> loadCheckpoint() async {
    final rows = await _db.query('checkpoint', where: 'id = 1');
    if (rows.isEmpty) return null;
    return SessionCheckpoint.decode(rows.single['payload'] as String);
  }

  @override
  Future<void> clearCheckpoint() async {
    await _db.delete('checkpoint', where: 'id = 1');
  }

  @override
  Future<int> takeNamedSeed(String name) async {
    final key = 'next_seed:$name';
    return _db.transaction((txn) async {
      final rows = await txn.query('meta', where: 'key = ?', whereArgs: [key]);
      final current = rows.isEmpty ? 1 : int.parse(rows.single['value'] as String);
      if (rows.isEmpty) {
        await txn.insert('meta', {'key': key, 'value': '${current + 1}'});
      } else {
        await txn.update('meta', {'value': '${current + 1}'}, where: 'key = ?', whereArgs: [key]);
      }
      return current;
    });
  }

  @override
  Future<void> saveGameCheckpoint(String gameId, String payload) async {
    await _db.insert('game_checkpoint', {
      'game_id': gameId,
      'payload': payload,
      'updated_at': _now().toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<String?> loadGameCheckpoint(String gameId) async {
    final rows = await _db.query('game_checkpoint', where: 'game_id = ?', whereArgs: [gameId]);
    if (rows.isEmpty) return null;
    return rows.single['payload'] as String;
  }

  @override
  Future<void> clearGameCheckpoint(String gameId) async {
    await _db.delete('game_checkpoint', where: 'game_id = ?', whereArgs: [gameId]);
  }

  @override
  Future<XpDecision> awardXp({
    required String questionId,
    required int xp,
    required int seed,
    required String mode,
  }) async {
    final decision = await _db.transaction((txn) async {
      final rows = await txn.query('xp_awards', where: 'question_id = ?', whereArgs: [questionId]);
      final existing = rows.isEmpty ? null : rows.single;
      final decision = decideXp(
        alreadyAwarded: existing != null,
        proposed: xp,
        existingEventId: existing?['event_id'] as String? ?? '',
        newEventId: newLocalId(),
      );
      if (!decision.duplicate && decision.granted > 0) {
        await txn.insert('xp_awards', {
          'question_id': questionId,
          'xp': decision.granted,
          'seed': seed,
          'mode': mode,
          'event_id': decision.eventId,
          'awarded_at': _now().toUtc().toIso8601String(),
        });
        await _enqueue(txn, syncPayload(decision.eventId, 'xp', _now(), {'amount': decision.granted}));
      }
      return decision;
    });
    if (!decision.duplicate && decision.granted > 0) _onQueued?.call();
    return decision;
  }

  @override
  Future<void> recordAttempt({
    required String questionId,
    required String gameId,
    required bool correct,
    required bool hintUsed,
  }) async {
    if (questionId.trim().isEmpty) throw ArgumentError('An attempt needs a question');
    if (gameId.trim().isEmpty) throw ArgumentError('An attempt needs a game');
    await _db.insert('attempts', {
      'question_id': questionId,
      'game_id': gameId,
      'correct': correct ? 1 : 0,
      'hint_used': hintUsed ? 1 : 0,
      'attempted_at': _now().toUtc().toIso8601String(),
    });
  }

  @override
  Future<List<SettledAttempt>> attempts() async {
    final rows = await _db.query('attempts', orderBy: 'id ASC');
    return [
      for (final row in rows)
        SettledAttempt(
          questionId: row['question_id'] as String,
          gameId: row['game_id'] as String,
          correct: (row['correct'] as int) == 1,
          hintUsed: (row['hint_used'] as int) == 1,
          attemptedAt: row['attempted_at'] as String,
        ),
    ];
  }

  @override
  Future<int> cleanRecallCount() async {
    final rows = await _db.rawQuery(
      'SELECT COUNT(DISTINCT question_id) AS count FROM attempts WHERE correct = 1 AND hint_used = 0',
    );
    return (rows.single['count'] as int?) ?? 0;
  }

  @override
  Future<void> recordPlay({required String gameId, required int xp}) async {
    if (xp < 0) throw ArgumentError('XP cannot be negative');
    if (gameId.trim().isEmpty) throw ArgumentError('A play needs a game');
    final now = _now();
    await _db.insert('plays', {'game_id': gameId, 'xp': xp, 'played_at': now.toUtc().toIso8601String()});
    await _enqueue(_db, syncPayload(newLocalId(), 'play', now, {'gameId': gameId}));
    final day = localDayKey(now);
    if (await readMeta(syncStreakMetaKey) != day) {
      await writeMeta(syncStreakMetaKey, day);
      await _enqueue(_db, syncPayload(newLocalId(), 'streak_day', now, {'day': day}));
    }
    _onQueued?.call();
  }

  @override
  Future<List<PlayRecord>> plays() async {
    final rows = await _db.query('plays', orderBy: 'id ASC');
    return [
      for (final row in rows)
        PlayRecord(gameId: row['game_id'] as String, xp: row['xp'] as int, playedAt: row['played_at'] as String),
    ];
  }

  @override
  Future<int> totalXp() async {
    final rows = await _db.rawQuery('SELECT COALESCE(SUM(xp), 0) AS total FROM xp_awards');
    return (rows.single['total'] as int?) ?? 0;
  }

  @override
  Future<String?> readMeta(String key) async {
    final rows = await _db.query('meta', where: 'key = ?', whereArgs: [key]);
    if (rows.isEmpty) return null;
    return rows.single['value'] as String;
  }

  @override
  Future<void> writeMeta(String key, String value) async {
    final existing = await readMeta(key);
    if (existing == null) {
      await _db.insert('meta', {'key': key, 'value': value});
    } else {
      await _db.update('meta', {'value': value}, where: 'key = ?', whereArgs: [key]);
    }
  }
}

FsrsCard _cardFrom(Map<String, Object?> row) {
  return FsrsCard(
    stability: (row['stability'] as num).toDouble(),
    difficulty: (row['difficulty'] as num).toDouble(),
    reps: row['reps'] as int,
    lapses: row['lapses'] as int,
    lastReview: row['last_review'] as int,
    due: row['due'] as int,
  );
}

Map<String, Object?> _cardColumns(FsrsCard card) {
  return {
    'stability': card.stability,
    'difficulty': card.difficulty,
    'reps': card.reps,
    'lapses': card.lapses,
    'last_review': card.lastReview,
    'due': card.due,
  };
}

String newLocalId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
