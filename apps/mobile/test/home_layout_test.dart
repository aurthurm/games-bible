import 'dart:io';

import 'package:bible_games/app/providers.dart';
import 'package:bible_games/features/gameplay/domain/local_round.dart';
import 'package:bible_games/features/gameplay/domain/daily_five.dart';
import 'package:bible_games/features/home/play_suggestion.dart';
import 'package:bible_games/features/gameplay/domain/find_the_evidence.dart';
import 'package:bible_games/features/gameplay/domain/finish_the_verse.dart';
import 'package:bible_games/features/gameplay/domain/verse_scramble.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:bible_games/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'reveal.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final pack = FinishTheVersePack.fromJsonString(
    File('assets/packs/finish_the_verse_v1.json').readAsStringSync(),
  );

  testWidgets('the suggestion fits a 360 by 640 phone', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          packProvider.overrideWithValue(pack),
          progressStoreProvider.overrideWithValue(MemoryProgressStore()),
        ],
        child: const BibleGamesApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final button = tester.getRect(find.byKey(const Key('suggestion-play')));
    expect(button.top, greaterThanOrEqualTo(0));
    expect(button.bottom, lessThanOrEqualTo(640));
    expect(button.width, greaterThanOrEqualTo(48));
    expect(button.height, greaterThanOrEqualTo(48));
    expect(tester.widget<Text>(find.byKey(const Key('suggestion-title'))).data, 'Daily Bible Five');
    expect(tester.widget<Text>(find.byKey(const Key('trail-step'))).data, 'Step 1 of 5 · Finish the Verse');
    expect(find.byKey(const Key('open-case')), findsOneWidget);

    final height = tester.view.physicalSize.height / tester.view.devicePixelRatio;
    for (final key in const ['play-now', 'who-am-i', 'verse-scramble', 'find-the-evidence', 'daily-five']) {
      final finder = find.byKey(Key(key));
      await reveal(tester, finder);
      final rect = tester.getRect(finder);
      expect(rect.width, greaterThanOrEqualTo(48), reason: key);
      expect(rect.height, greaterThanOrEqualTo(48), reason: key);
      expect(rect.right, lessThanOrEqualTo(360), reason: key);
      expect(rect.top, greaterThanOrEqualTo(0), reason: key);
      expect(rect.bottom, lessThanOrEqualTo(height), reason: key);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('large text on a small phone does not overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(() => tester.platformDispatcher.clearTextScaleFactorTestValue());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          packProvider.overrideWithValue(pack),
          progressStoreProvider.overrideWithValue(MemoryProgressStore()),
        ],
        child: const BibleGamesApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await reveal(tester, find.byKey(const Key('about-link')));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the home suggestion follows games already played', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final today = isoDate(DateTime.now());
    final store = MemoryProgressStore();
    await store.saveGameCheckpoint(
      dailyFiveGameId,
      DailyTrail(
        date: today,
        seed: 1,
        steps: [
          for (final kind in [DailyKind.finish, DailyKind.who, DailyKind.scramble, DailyKind.evidence, DailyKind.who])
            DailyStep(
              kind: kind,
              itemId: kind.name,
              title: kind.name,
              done: true,
              correct: true,
              xpGranted: 10,
            ),
        ],
        index: 5,
        completed: true,
      ).encode(),
    );
    await store.recordPlay(gameId: finishTheVerseGameId, xp: 100);
    await store.recordPlay(gameId: verseScrambleGameId, xp: 100);
    await store.recordPlay(gameId: findTheEvidenceGameId, xp: 100);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          packProvider.overrideWithValue(pack),
          progressStoreProvider.overrideWithValue(store),
        ],
        child: const BibleGamesApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.widget<Text>(find.byKey(const Key('suggestion-title'))).data, 'Daily Bible Five');
    expect(tester.widget<Text>(find.byKey(const Key('trail-step'))).data, 'Finished for today');
    expect(find.byKey(const Key('open-case')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('game-search')), 'Who Am I');
    await tester.pumpAndSettle();
    await reveal(tester, find.byKey(const Key('who-am-i')));
    expect(find.byKey(const Key('who-am-i')), findsOneWidget);
    expect(find.byKey(const Key('play-now')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a category shows only its games', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          packProvider.overrideWithValue(pack),
          progressStoreProvider.overrideWithValue(MemoryProgressStore()),
        ],
        child: const BibleGamesApp(),
      ),
    );
    await tester.pumpAndSettle();

    await reveal(tester, find.byKey(const Key('category-$categoryRecall')));
    await tester.tap(find.byKey(const Key('category-$categoryRecall')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('play-now')), findsOneWidget);
    await reveal(tester, find.byKey(const Key('chapter')));
    expect(find.byKey(const Key('chapter')), findsOneWidget);
    expect(find.byKey(const Key('connections')), findsNothing);
    expect(find.byKey(const Key('who-am-i')), findsNothing);
    expect(find.byKey(const Key('daily-five')), findsNothing);
    expect(find.byKey(const Key('category-$categoryWords')), findsOneWidget);

    await reveal(tester, find.byKey(const Key('category-$allGamesCategory')));
    await tester.tap(find.byKey(const Key('category-$allGamesCategory')));
    await tester.pumpAndSettle();
    await reveal(tester, find.byKey(const Key('daily-five')));
    expect(find.byKey(const Key('daily-five')), findsOneWidget);
    await reveal(tester, find.byKey(const Key('who-am-i')));
    expect(find.byKey(const Key('who-am-i')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('theme trail answers and pauses on a small phone', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final local = LocalRoundPack.fromJsonString(
      File('assets/packs/remaining_p1_v1.json').readAsStringSync(),
    ).merge(LocalRoundPack.fromJsonString(File('assets/packs/local_p2_v1.json').readAsStringSync()));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          packProvider.overrideWithValue(pack),
          localRoundPackProvider.overrideWithValue(local),
          progressStoreProvider.overrideWithValue(MemoryProgressStore()),
        ],
        child: const BibleGamesApp(),
      ),
    );
    await tester.pumpAndSettle();
    await reveal(tester, find.byKey(const Key('theme-trail')));
    await tester.tap(find.byKey(const Key('theme-trail')));
    await tester.pumpAndSettle();
    expect(find.textContaining('does not decide a doctrine'), findsOneWidget);
    await tester.tap(find.byKey(const Key('local-choice-0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('local-submit')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Jesus wept'), findsWidgets);
    await tester.tap(find.byKey(const Key('local-pause')));
    await tester.pumpAndSettle();
    await reveal(tester, find.byKey(const Key('theme-trail-resume')));
    expect(find.byKey(const Key('theme-trail-resume')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the detective draft picture fits a small phone', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final local = LocalRoundPack.fromJsonString(
      File('assets/packs/remaining_p1_v1.json').readAsStringSync(),
    ).merge(LocalRoundPack.fromJsonString(File('assets/packs/local_p2_v1.json').readAsStringSync())).merge(
      LocalRoundPack.fromJsonString(File('assets/packs/draft_scenes_v1.json').readAsStringSync()),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          packProvider.overrideWithValue(pack),
          localRoundPackProvider.overrideWithValue(local),
          progressStoreProvider.overrideWithValue(MemoryProgressStore()),
        ],
        child: const BibleGamesApp(),
      ),
    );
    await tester.pumpAndSettle();
    await reveal(tester, find.byKey(const Key('bible-detective')));
    await tester.tap(find.byKey(const Key('bible-detective')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('scene-image')), findsOneWidget);
    expect(find.byKey(const Key('spot-1')), findsOneWidget);
    expect(find.byKey(const Key('spot-2')), findsOneWidget);
    expect(find.byKey(const Key('spot-3')), findsOneWidget);
    await tester.tap(find.byKey(const Key('spot-2')));
    await tester.pump();
    expect(find.text('Spot 2 opens this question.'), findsOneWidget);
    await reveal(tester, find.byKey(const Key('local-choice-0')));
    expect(find.byKey(const Key('local-choice-0')), findsOneWidget);
    expect(find.textContaining('Unreviewed draft'), findsOneWidget);
    expect(find.textContaining('Fictional courtyard'), findsOneWidget);
    final image = tester.getRect(find.byKey(const Key('scene-image')));
    expect(image.width, lessThanOrEqualTo(360));
    expect(image.height, greaterThanOrEqualTo(48));
    expect(tester.takeException(), isNull);
  });
}
