import 'dart:convert';
import 'dart:io';

import 'package:bible_games/app/providers.dart';
import 'package:bible_games/app/router.dart';
import 'package:bible_games/features/gameplay/application/daily_board_session.dart';
import 'package:bible_games/features/gameplay/application/daily_five_session.dart';
import 'package:bible_games/features/gameplay/domain/connections.dart';
import 'package:bible_games/features/gameplay/domain/daily_connections.dart';
import 'package:bible_games/features/gameplay/domain/daily_five.dart';
import 'package:bible_games/features/gameplay/domain/find_the_evidence.dart';
import 'package:bible_games/features/gameplay/domain/finish_the_verse.dart';
import 'package:bible_games/features/gameplay/domain/fsrs.dart';
import 'package:bible_games/features/gameplay/domain/memory_due.dart';
import 'package:bible_games/features/gameplay/domain/server_daily.dart';
import 'package:bible_games/features/gameplay/domain/verse_scramble.dart';
import 'package:bible_games/features/gameplay/domain/who_am_i.dart';
import 'package:bible_games/features/home/review_queue.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:bible_games/features/together/room_api.dart';
import 'package:bible_games/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_api.dart';

void main() {
  test('the phone sends its UTC offset in whole minutes', () {
    expect(tzOffsetQuery(const Duration(hours: 14)), 'tzOffsetMinutes=840');
    expect(tzOffsetQuery(const Duration(hours: -3, minutes: -30)), 'tzOffsetMinutes=-210');
  });

  TestWidgetsFlutterBinding.ensureInitialized();

  const date = '2026-11-25';
  final finish = FinishTheVersePack.fromJsonString(File('assets/packs/finish_the_verse_v1.json').readAsStringSync());
  final who = WhoAmIPack.fromJsonString(File('assets/packs/who_am_i_v1.json').readAsStringSync());
  final scramble = VerseScramblePack.fromJsonString(File('assets/packs/verse_scramble_v1.json').readAsStringSync());
  final evidence = FindTheEvidencePack.fromJsonString(
    File('assets/packs/find_the_evidence_v1.json').readAsStringSync(),
  );
  final connections = ConnectionsPack.fromJsonString(File('assets/packs/bible_connections_v1.json').readAsStringSync());
  final boardItem = activeBoards(connections).first;

  Map<String, Object?> serverDaily({Map<String, Object?>? yours}) {
    final trail = buildDailyTrail(date: date, finish: finish, who: who, scramble: scramble, evidence: evidence);
    const games = {
      DailyKind.finish: 'g01-finish-the-verse',
      DailyKind.who: 'g03-who-am-i',
      DailyKind.scramble: 'g11-verse-scramble',
      DailyKind.evidence: 'g28-find-the-evidence',
    };
    return {
      'date': date,
      'tz': 'UTC',
      'today': date,
      'five': {
        'steps': [
          for (var index = 0; index < trail.steps.length; index++)
            {
              'position': index,
              'gameId': games[trail.steps[index].kind],
              'itemId': trail.steps[index].itemId,
              'title': trail.steps[index].title,
              'engine': 'answer',
            },
        ],
      },
      'connections': {
        'id': boardItem.id,
        'title': boardItem.title,
        'words': boardItem.words.reversed.toList(),
        'groupCount': 4,
        'groupSize': 4,
        'maxMistakes': 4,
      },
      'yours': yours,
    };
  }

  group('daily connections rules', () {
    final board = boardFromPack(connections, id: boardItem.id, words: boardItem.words.reversed.toList())!;

    test('a replay follows the server rules and builds the same colours-only grid', () {
      final wrong = [...board.groups[0].words.take(3), board.groups[1].words.first];
      var replay = guessWords(board, DailyReplay.empty, wrong).replay!;
      expect(replay.mistakes, 1);
      expect(replay.lastWasOneAway, isTrue);
      replay = guessWords(board, replay, board.groups[0].words).replay!;
      replay = guessWords(board, replay, board.groups[1].words).replay!;
      expect(replay.solved, [0, 1]);
      expect(guessWords(board, replay, wrong).problem, GuessProblem.alreadyTried);
      expect(guessWords(board, replay, board.groups[0].words).problem, GuessProblem.alreadyTried);
      expect(
        shareGrid(date, [true, true, false, true, true], replay),
        'Bible Games Daily $date\nFive 🟩🟩🟥🟩🟩 4/5\nConnections 2/4\n🟨🟨🟨🟩\n🟨🟨🟨🟨\n🟩🟩🟩🟩',
      );
      for (final group in board.groups) {
        for (final word in group.words) {
          expect(shareGrid(date, [true], replay).contains(word), isFalse);
        }
      }
    });

    test('four mistakes end the board', () {
      var replay = DailyReplay.empty;
      final picks = [
        [board.groups[0].words[0], board.groups[0].words[1], board.groups[1].words[0], board.groups[1].words[1]],
        [board.groups[0].words[0], board.groups[0].words[2], board.groups[2].words[0], board.groups[2].words[1]],
        [board.groups[0].words[0], board.groups[0].words[3], board.groups[3].words[0], board.groups[3].words[1]],
        [board.groups[1].words[0], board.groups[1].words[2], board.groups[2].words[2], board.groups[3].words[2]],
      ];
      for (final pick in picks) {
        replay = guessWords(board, replay, pick).replay!;
      }
      expect(replay.failed, isTrue);
      expect(guessWords(board, replay, board.groups[0].words).problem, GuessProblem.finished);
    });

    test('a board missing from the pack, or with other words, is not used', () {
      expect(boardFromPack(connections, id: 'nope', words: board.words), isNull);
      expect(boardFromPack(connections, id: boardItem.id, words: board.words.take(15).toList()), isNull);
    });

    test('the local board is the same for one date', () {
      final one = localDailyBoard(connections, date, dailySeed(date))!;
      final two = localDailyBoard(connections, date, dailySeed(date))!;
      expect(two.words, one.words);
      expect(one.words.length, 16);
    });
  });

  group('server daily', () {
    test('every step resolves from the local packs by item id', () {
      final daily = ServerDaily.parse(serverDaily())!;
      final trail = trailFromServer(daily, finish: finish, who: who, scramble: scramble, evidence: evidence)!;
      expect(trail.server, isTrue);
      expect(trail.steps.length, 5);
      expect(trail.steps.map((step) => step.kind).toList(), [
        DailyKind.finish,
        DailyKind.who,
        DailyKind.scramble,
        DailyKind.evidence,
        DailyKind.who,
      ]);
      expect(DailyTrail.decode(trail.encode()).server, isTrue);
    });

    test('an item this phone does not have sends the player to the local daily', () {
      final raw = serverDaily();
      ((raw['five'] as Map)['steps'] as List)[2]['itemId'] = 'missing-item';
      final daily = ServerDaily.parse(raw)!;
      expect(trailFromServer(daily, finish: finish, who: who, scramble: scramble, evidence: evidence), isNull);
    });

    test('a result already on the server finishes the day here', () {
      final yours = {
        'date': date,
        'score': 800,
        'maxScore': 900,
        'five': {
          'correct': 4,
          'total': 5,
          'steps': [true, true, false, true, true],
        },
        'connections': {'solved': 4, 'mistakes': 1},
        'grid': 'Bible Games Daily $date',
        'duplicate': false,
      };
      final daily = ServerDaily.parse(serverDaily(yours: yours))!;
      expect(daily.yours!.score, 800);
      final trail = trailFromServer(daily, finish: finish, who: who, scramble: scramble, evidence: evidence)!;
      final done = finishedTrail(trail, daily.yours!);
      expect(done.completed, isTrue);
      expect(done.steps.map((step) => step.correct).toList(), [true, true, false, true, true]);
    });
  });

  group('verse memory feeds review and the local daily', () {
    final verse = finish.items.firstWhere((item) => !item.withdrawn);
    final start = DateTime.utc(2026, 11, 1, 8);

    test('a due verse joins the review queue and a fresh one does not', () {
      final card = fsrsReview(null, 1, start.millisecondsSinceEpoch);
      final cards = {verse.verseId: card};
      final soon = start.add(const Duration(hours: 1));
      final later = start.add(const Duration(days: 2));
      expect(memoryReviews(cards, soon, finish: finish, scramble: scramble), isEmpty);
      final due = memoryReviews(cards, later, finish: finish, scramble: scramble);
      expect(due.map((item) => item.gameId).toSet(), anyOf({finishTheVerseGameId}, {verseScrambleGameId}));
      expect(due.first.questionId.isNotEmpty, isTrue);
      final merged = mergeReviews(due, due);
      expect(merged.length, due.length);
    });

    test('the local Daily Five deals a due verse for Finish the Verse', () {
      final other = finish.items.where((item) => !item.withdrawn && item.verseId != verse.verseId).toList();
      final card = fsrsReview(null, 1, start.millisecondsSinceEpoch);
      final due = dueVerses(
        {verse.verseId: card},
        start.add(const Duration(days: 3)),
        finish: finish,
        scramble: scramble,
      );
      final plain = buildDailyTrail(date: date, finish: finish, who: who, scramble: scramble, evidence: evidence);
      final fed = buildDailyTrail(
        date: date,
        finish: finish,
        who: who,
        scramble: scramble,
        evidence: evidence,
        due: due,
      );
      expect(other, isNotEmpty);
      expect(fed.steps.first.itemId, verse.id);
      expect(fed.steps.first.title, contains('due for review'));
      expect(fed.steps[1].itemId, plain.steps[1].itemId);
      expect(fed.steps[3].itemId, plain.steps[3].itemId);
    });
  });

  group('the Daily screens', () {
    Future<ProviderContainer> open(
      WidgetTester tester,
      MemoryProgressStore store,
      FakeApi? api,
      List<String> clipboard,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') clipboard.add((call.arguments as Map)['text'] as String);
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dailyDateProvider.overrideWithValue(date),
            packProvider.overrideWithValue(finish),
            whoPackProvider.overrideWithValue(who),
            scramblePackProvider.overrideWithValue(scramble),
            evidencePackProvider.overrideWithValue(evidence),
            connectionsPackProvider.overrideWithValue(connections),
            progressStoreProvider.overrideWithValue(store),
            if (api != null) roomApiFactoryProvider.overrideWithValue((url) => api),
          ],
          child: const BibleGamesApp(),
        ),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(tester.element(find.byType(BibleGamesApp)));
      container.read(routerProvider).go('/daily');
      await tester.pumpAndSettle();
      return container;
    }

    Future<void> playBoard(WidgetTester tester, List<List<String>> groups) async {
      for (final words in groups) {
        for (final word in words) {
          await tester.tap(find.byKey(Key('daily-word-$word')));
          await tester.pump();
        }
        await tester.tap(find.byKey(const Key('daily-submit')));
        await tester.pumpAndSettle();
      }
    }

    testWidgets('the shared daily is played, sent, and shared as colours only', (tester) async {
      final store = MemoryProgressStore();
      store.meta['server_url'] = 'http://fake';
      final calls = <String>[];
      Map<String, Object?>? posted;
      final clipboard = <String>[];
      final api = FakeApi((method, path, body, token) {
        calls.add('$method $path');
        if (method == 'GET') return serverDaily();
        posted = body;
        return {
          'date': date,
          'score': 900,
          'maxScore': 900,
          'five': {
            'correct': 5,
            'total': 5,
            'steps': [true, true, true, true, true],
          },
          'connections': {'solved': 4, 'mistakes': 0},
          'grid': 'Bible Games Daily $date\nFive 🟩🟩🟩🟩🟩 5/5\nConnections 4/4',
          'duplicate': false,
        };
      });
      final container = await open(tester, store, api, clipboard);
      expect(calls.first, 'GET /v1/daily?date=$date&${tzOffsetQuery()}');
      expect(find.byKey(const Key('daily-shared')), findsOneWidget);
      expect(container.read(dailyFiveControllerProvider)!.server, isTrue);

      for (var step = 0; step < 5; step++) {
        await container.read(dailyFiveControllerProvider.notifier).record(correct: true, xpGranted: 100);
      }
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('daily-connections-play')));
      await tester.pumpAndSettle();

      final board = container.read(dailyBoardControllerProvider).board!;
      await playBoard(tester, [for (final group in board.groups) group.words]);
      expect(find.byKey(const Key('daily-connections-done')), findsOneWidget);
      await tester.tap(find.byKey(const Key('daily-connections-done')));
      await tester.pumpAndSettle();

      expect(posted!['five'], [true, true, true, true, true]);
      expect(((posted!['connections'] as Map)['guesses'] as List).length, 4);
      expect(calls.last, 'POST /v1/daily/$date/result?${tzOffsetQuery()}');
      expect(find.byKey(const Key('daily-score')), findsOneWidget);
      expect(find.text('Score 900 of 900'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('daily-share')));
      await tester.tap(find.byKey(const Key('daily-share')));
      await tester.pump();
      expect(clipboard.single, contains('Connections 4/4'));
      for (final group in board.groups) {
        for (final word in group.words) {
          expect(clipboard.single.contains(word), isFalse);
        }
      }
      expect((await store.pendingSyncEvents()).any((event) => event.payload['type'] == 'xp'), isTrue);
    });

    testWidgets('an unreachable server falls back to the local daily and the result stays on the phone', (
      tester,
    ) async {
      final store = MemoryProgressStore();
      store.meta['server_url'] = 'http://fake';
      final clipboard = <String>[];
      final api = FakeApi(
        (method, path, body, token) => throw RoomApiException('The room server could not be reached.'),
      );
      final container = await open(tester, store, api, clipboard);
      expect(find.byKey(const Key('daily-local')), findsOneWidget);
      expect(container.read(dailyFiveControllerProvider)!.server, isFalse);

      for (var step = 0; step < 5; step++) {
        await container
            .read(dailyFiveControllerProvider.notifier)
            .record(correct: step != 2, xpGranted: step == 2 ? 0 : 100);
      }
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('daily-connections-play')));
      await tester.pumpAndSettle();
      final board = container.read(dailyBoardControllerProvider).board!;
      await playBoard(tester, [for (final group in board.groups) group.words]);
      await tester.tap(find.byKey(const Key('daily-connections-done')));
      await tester.pumpAndSettle();

      final result = container.read(dailyBoardControllerProvider).result!;
      expect(result.submitted, isFalse);
      expect(result.score, 800);
      expect(result.grid, contains('Five 🟩🟩🟥🟩🟩 4/5'));
      expect(find.text('Score 800 of 900'), findsOneWidget);
      expect(DailyResult.decode(await store.loadGameCheckpoint(dailyResultCheckpoint))!.score, 800);
    });

    testWidgets('a wrong guess costs a mistake and says when it is one away', (tester) async {
      final store = MemoryProgressStore();
      final container = await open(tester, store, null, []);
      for (var step = 0; step < 5; step++) {
        await container.read(dailyFiveControllerProvider.notifier).record(correct: true, xpGranted: 100);
      }
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('daily-connections-play')));
      await tester.pumpAndSettle();
      final board = container.read(dailyBoardControllerProvider).board!;
      await playBoard(tester, [
        [...board.groups[0].words.take(3), board.groups[1].words.first],
      ]);
      expect(find.text('One away.'), findsOneWidget);
      expect(container.read(dailyBoardControllerProvider).replay.mistakes, 1);
      expect(find.bySemanticsLabel('Mistakes left: 3 of 4'), findsOneWidget);
    });
  });

  test('the share payload is valid JSON for the server', () {
    final board = boardFromPack(connections, id: boardItem.id, words: boardItem.words)!;
    final replay = replayFrom(board, [for (final group in board.groups) group.words]);
    final body = jsonEncode({
      'five': [true, true, true, true, true],
      'connections': {'guesses': replay.guesses},
    });
    expect((jsonDecode(body)['connections']['guesses'] as List).length, 4);
    expect(replay.completed, isTrue);
  });
}
