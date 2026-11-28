import 'dart:convert';
import 'dart:io';

import 'package:bible_games/app/providers.dart';
import 'package:bible_games/app/settings.dart';
import 'package:bible_games/design_system/choice_tile.dart';
import 'package:bible_games/features/gameplay/application/local_round_session.dart';
import 'package:bible_games/features/gameplay/domain/finish_the_verse.dart';
import 'package:bible_games/features/gameplay/domain/local_round.dart';
import 'package:bible_games/features/gameplay/presentation/local_round_screen.dart';
import 'package:bible_games/features/home/game_shelves.dart';
import 'package:bible_games/features/progress/progress_screen.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:bible_games/features/settings/settings_screen.dart';
import 'package:bible_games/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Map<String, Object?> _item(int number) => {
  'id': 'q$number',
  'prompt': 'Question $number',
  'options': ['Right $number', 'Wrong $number', 'Other $number', 'Else $number'],
  'answer': 'Right $number',
  'note': 'Note $number',
  'evidence': [
    {'reference': 'Gen 1:$number', 'verseId': 'v$number', 'text': 'Verse text $number'},
  ],
};

LocalRoundPack _pack({int items = 7, int roundSize = 1, bool hideOdd = false}) {
  return LocalRoundPack.fromJsonString(
    jsonEncode({
      'practiceOnly': true,
      'independentReview': false,
      'rightsStatus': 'test',
      'scoring': {'correct': 100, 'incorrect': 0},
      'blocked': <Object?>[],
      'games': [
        {
          'id': 'true-false',
          'title': 'True or False',
          'kind': 'choose',
          'roundSize': roundSize,
          'items': [for (var number = 1; number <= items; number++) _item(number)],
        },
        {
          'id': 'odd-one-out',
          'title': 'Odd One Out Test',
          'kind': 'choose',
          'roundSize': 1,
          'hidden': hideOdd,
          'items': [for (var number = 1; number <= items; number++) _item(number)],
        },
      ],
    }),
  );
}

PlayRecord _play(DateTime day) => PlayRecord(gameId: 'g', xp: 0, playedAt: day.toUtc().toIso8601String());

Future<ProviderContainer> _openRound(WidgetTester tester, MemoryProgressStore store, {LocalRoundPack? pack}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        progressStoreProvider.overrideWithValue(store),
        localRoundPackProvider.overrideWithValue(pack ?? _pack()),
      ],
      child: const MaterialApp(home: LocalRoundScreen()),
    ),
  );
  final container = ProviderScope.containerOf(tester.element(find.byType(LocalRoundScreen)));
  await container.read(localRoundControllerProvider.notifier).start('true-false');
  await tester.pumpAndSettle();
  return container;
}

void main() {
  final calls = <String>[];

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      calls.add('${call.method} ${call.arguments}');
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null);
  });

  group('round size', () {
    test('a pack with roundSize 1 deals five, or the whole pack when smaller', () {
      expect(localRoundCount(_pack(items: 12).tryGame('true-false')!), 5);
      expect(localRoundCount(_pack(items: 3).tryGame('true-false')!), 3);
      expect(localRoundCount(_pack(items: 30, roundSize: 20).tryGame('true-false')!), 10);
    });

    test('the next seed starts where the last round ended', () {
      final game = _pack(items: 12).tryGame('true-false')!;
      final first = localSessionForSeed(game, 1).map((item) => item.id).toList();
      final second = localSessionForSeed(game, 2).map((item) => item.id).toList();
      expect(first, ['q1', 'q2', 'q3', 'q4', 'q5']);
      expect(second, ['q6', 'q7', 'q8', 'q9', 'q10']);
    });
  });

  group('instant feedback', () {
    test('an answer is judged and marked at once, then the round completes with its marks', () async {
      final store = MemoryProgressStore();
      final session = LocalRoundSession(pack: _pack(), store: store);
      await session.start('true-false');
      expect(session.state.items, hasLength(5));
      expect(session.state.browsing, isFalse);

      session.select('Wrong 1');
      await session.submit();
      expect(session.state.pending!.correct, isFalse);
      expect(session.state.marks.single.correct, isFalse);
      await session.continueRound();

      for (var step = 1; step < 5; step++) {
        session.select(session.state.current!.answer);
        await session.submit();
        expect(session.state.pending!.correct, isTrue);
        await session.continueRound();
      }
      expect(session.state.phase, LocalPhase.complete);
      expect(session.state.marks, hasLength(5));
      expect(session.state.marks.where((mark) => mark.correct), hasLength(4));
      expect(session.state.sessionXp, 400);
    });

    test('the marks survive a restart so the answers list can be read later', () async {
      final store = MemoryProgressStore();
      final session = LocalRoundSession(pack: _pack(), store: store);
      await session.start('true-false');
      session.select(session.state.current!.answer);
      await session.submit();
      final resumed = LocalRoundSession(pack: _pack(), store: store);
      expect(await resumed.resume('true-false'), isTrue);
      expect(resumed.state.marks.single.correct, isTrue);
    });

    testWidgets('a wrong pick shows the right tile with an icon, buzzes, and is announced', (tester) async {
      await _openRound(tester, MemoryProgressStore());
      final wrong = find.widgetWithText(ChoiceTile, 'Wrong 1');
      final right = find.widgetWithText(ChoiceTile, 'Right 1');
      expect(wrong, findsOneWidget);
      await tester.tap(wrong);
      await tester.pump();
      expect(find.descendant(of: wrong, matching: find.byIcon(Icons.radio_button_checked)), findsOneWidget);

      await tester.tap(find.byKey(const Key('local-submit')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('local-result')), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const Key('local-result'))).data, 'Not this answer.');
      expect(find.descendant(of: wrong, matching: find.byIcon(Icons.cancel)), findsOneWidget);
      expect(find.descendant(of: right, matching: find.byIcon(Icons.check_circle)), findsOneWidget);
      expect(calls.where((call) => call.startsWith('HapticFeedback.vibrate')), isNotEmpty);
      expect(calls.where((call) => call.contains('SystemSoundType.alert')), isEmpty);

      final handle = tester.ensureSemantics();
      expect(
        tester.getSemantics(find.bySemanticsLabel(RegExp(r'^Not this answer'))),
        isSemantics(isLiveRegion: true),
      );
      expect(find.bySemanticsLabel(RegExp(r'^Correct answer\. Right 1')), findsOneWidget);
      handle.dispose();
    });

    testWidgets('a right pick says correct, awards XP, and the finish shows an optional answers list', (tester) async {
      final container = await _openRound(tester, MemoryProgressStore());
      for (var step = 0; step < 5; step++) {
        final answer = container.read(localRoundControllerProvider).current!.answer;
        await tester.tap(find.widgetWithText(ChoiceTile, answer));
        await tester.pump();
        await tester.tap(find.byKey(const Key('local-submit')));
        await tester.pumpAndSettle();
        expect(tester.widget<Text>(find.byKey(const Key('local-result'))).data, 'Correct');
        expect(find.text('+100 XP'), findsOneWidget);
        await tester.tap(find.byKey(const Key('local-continue')));
        await tester.pumpAndSettle();
      }
      expect(find.byKey(const Key('celebration')), findsOneWidget);
      expect(find.text('500 practice XP'), findsOneWidget);
      expect(find.text('5 of 5 correct'), findsOneWidget);
      expect(find.text('Note 1'), findsNothing);
      await tester.tap(find.byKey(const Key('local-answers')));
      await tester.pumpAndSettle();
      expect(find.text('Note 1'), findsOneWidget);
    });
  });

  group('settings', () {
    testWidgets('sound, haptics, motion, and tilt persist through the progress store', (tester) async {
      final store = MemoryProgressStore();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [progressStoreProvider.overrideWithValue(store)],
          child: const MaterialApp(home: SettingsScreen()),
        ),
      );
      await tester.pump();
      expect(tester.widget<SwitchListTile>(find.byKey(const Key('setting-sound'))).value, isFalse);
      expect(tester.widget<SwitchListTile>(find.byKey(const Key('setting-haptics'))).value, isTrue);
      expect(tester.widget<SwitchListTile>(find.byKey(const Key('setting-tilt'))).value, isTrue);

      await tester.tap(find.byKey(const Key('setting-sound')));
      await tester.tap(find.byKey(const Key('setting-tilt')));
      await tester.tap(find.byKey(const Key('setting-haptics')));
      await tester.tap(find.byKey(const Key('setting-motion')));
      await tester.pumpAndSettle();
      expect(await store.readMeta(soundSettingKey), 'on');
      expect(await store.readMeta(hapticsSettingKey), 'off');
      expect(await store.readMeta(motionSettingKey), 'off');
      expect(await store.readMeta(tiltSettingKey), 'off');

      final container = ProviderContainer(overrides: [progressStoreProvider.overrideWithValue(store)]);
      addTearDown(container.dispose);
      container.read(settingsProvider);
      await tester.pump();
      final loaded = container.read(settingsProvider);
      expect([loaded.sound, loaded.haptics, loaded.motion, loaded.tilt], [true, false, false, false]);
    });

    testWidgets('haptics off is silent, sound on clicks', (tester) async {
      final store = MemoryProgressStore();
      await store.writeMeta(hapticsSettingKey, 'off');
      await store.writeMeta(soundSettingKey, 'on');
      await _openRound(tester, store);
      await tester.pump();
      await tester.tap(find.widgetWithText(ChoiceTile, 'Wrong 1'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('local-submit')));
      await tester.pumpAndSettle();
      expect(calls.where((call) => call.startsWith('HapticFeedback.vibrate')), isEmpty);
      expect(calls.where((call) => call.contains('SystemSoundType.alert')), isNotEmpty);
    });

    testWidgets('the motion switch and the system setting both stop animation', (tester) async {
      final store = MemoryProgressStore();
      Duration tileDuration() {
        final container = find.descendant(of: find.byType(ChoiceTile).first, matching: find.byType(AnimatedContainer));
        return tester.widget<AnimatedContainer>(container.first).duration;
      }

      final container = await _openRound(tester, store);
      expect(tileDuration(), isNot(Duration.zero));

      await container.read(settingsProvider.notifier).setMotion(false);
      await tester.pumpAndSettle();
      expect(tileDuration(), Duration.zero);

      await container.read(settingsProvider.notifier).setMotion(true);
      await tester.pumpAndSettle();
      expect(tileDuration(), isNot(Duration.zero));

      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await tester.pumpAndSettle();
      expect(tileDuration(), Duration.zero);
    });
  });

  group('daily streak', () {
    final now = DateTime(2026, 11, 28, 15);

    test('consecutive days count, a gap resets, and one play a day is enough', () {
      final plays = [
        _play(DateTime(2026, 11, 28, 9)),
        _play(DateTime(2026, 11, 28, 21)),
        _play(DateTime(2026, 11, 27, 12)),
        _play(DateTime(2026, 11, 26, 12)),
        _play(DateTime(2026, 11, 20, 12)),
        _play(DateTime(2026, 11, 19, 12)),
      ];
      final streak = dailyStreak(plays, now);
      expect(streak.current, 3);
      expect(streak.best, 3);
      expect(streak.playedToday, isTrue);
    });

    test('yesterday keeps it alive, two days ago ends it, and no plays is zero', () {
      final yesterday = dailyStreak([_play(DateTime(2026, 11, 27, 12)), _play(DateTime(2026, 11, 26, 12))], now);
      expect([yesterday.current, yesterday.playedToday], [2, false]);
      final lapsed = dailyStreak([_play(DateTime(2026, 11, 26, 12)), _play(DateTime(2026, 11, 25, 12)), _play(DateTime(2026, 11, 24, 12))], now);
      expect([lapsed.current, lapsed.best], [0, 3]);
      expect(dailyStreak(const [], now).current, 0);
    });

    testWidgets('the Progress screen shows the streak from play history', (tester) async {
      final store = MemoryProgressStore();
      final today = DateTime.now();
      for (var back = 0; back < 3; back++) {
        store.clock = () => today.subtract(Duration(days: back));
        await store.recordPlay(gameId: 'who-am-i', xp: 0);
      }
      await tester.pumpWidget(
        ProviderScope(
          overrides: [progressStoreProvider.overrideWithValue(store)],
          child: const MaterialApp(home: ProgressScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.byKey(const Key('streak-days'))).data, '3');
      expect(find.byKey(const Key('settings-link')), findsOneWidget);
    });

    testWidgets('the home shows the streak and a settings link', (tester) async {
      final store = MemoryProgressStore();
      final today = DateTime.now();
      for (var back = 0; back < 2; back++) {
        store.clock = () => today.subtract(Duration(days: back));
        await store.recordPlay(gameId: 'who-am-i', xp: 0);
      }
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            packProvider.overrideWithValue(FinishTheVersePack.fromJsonString(File('assets/packs/finish_the_verse_v1.json').readAsStringSync())),
            progressStoreProvider.overrideWithValue(store),
          ],
          child: const BibleGamesApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('2-day streak'), findsOneWidget);
      await tester.dragUntilVisible(find.byKey(const Key('settings-link')), find.byKey(const Key('home-list')), const Offset(0, -300));
      expect(find.byKey(const Key('settings-link')), findsOneWidget);
    });
  });

  group('hidden modes', () {
    test('only packs that mark a mode hidden hide it', () {
      expect(hiddenGames(_pack()), isEmpty);
      expect(hiddenGames(_pack(hideOdd: true)), {'odd-one-out'});
    });

    for (final hidden in [false, true]) {
      testWidgets('a hidden mode is ${hidden ? 'absent from' : 'present on'} the shelves', (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              packProvider.overrideWithValue(FinishTheVersePack.fromJsonString(File('assets/packs/finish_the_verse_v1.json').readAsStringSync())),
              progressStoreProvider.overrideWithValue(MemoryProgressStore()),
              hiddenGamesProvider.overrideWithValue(hidden ? {'odd-one-out'} : const {}),
            ],
            child: const BibleGamesApp(),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('game-search')), 'Odd One Out');
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('odd-one-out')), hidden ? findsNothing : findsOneWidget);
      });
    }
  });
}
