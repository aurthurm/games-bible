import 'dart:io';

import 'package:bible_games/app/providers.dart';
import 'package:bible_games/features/gameplay/domain/local_round.dart';
import 'package:bible_games/features/gameplay/domain/daily_five.dart';
import 'package:bible_games/features/home/game_shelves.dart';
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
    expect(
      tester.widget<Text>(find.byKey(const Key('suggestion-title'))).data,
      'Daily Bible Five',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('trail-step'))).data,
      'Step 1 of 5 · Finish the Verse',
    );
    expect(find.byKey(const Key('open-case')), findsNothing);

    final height =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    for (final key in const [
      'play-now',
      'who-am-i',
      'verse-scramble',
      'find-the-evidence',
      'daily-five',
    ]) {
      final finder = find.byKey(Key(key));
      await reveal(tester, finder);
      final rect = tester.getRect(finder);
      expect(rect.width, gameTileWidth, reason: key);
      expect(rect.height, greaterThanOrEqualTo(48), reason: key);
      expect(rect.right, lessThanOrEqualTo(360), reason: key);
      expect(rect.top, greaterThanOrEqualTo(0), reason: key);
      expect(rect.bottom, lessThanOrEqualTo(height), reason: key);
    }
    await reveal(tester, find.byKey(const Key('play-now')));
    final first = tester.getRect(find.byKey(const Key('play-now')));
    final second = tester.getRect(find.byKey(const Key('chapter')));
    final peek = tester.getRect(find.byKey(const Key('name-that-book')));
    expect(second.left, greaterThan(first.right));
    expect(second.right, lessThanOrEqualTo(360));
    expect(peek.left, lessThan(360));
    expect(peek.right, greaterThan(360));
    expect(tester.takeException(), isNull);
  });

  testWidgets('large text on a small phone does not overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(
      () => tester.platformDispatcher.clearTextScaleFactorTestValue(),
    );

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
    await reveal(tester, find.byKey(const Key('shelf-words')));
    expect(tester.takeException(), isNull);
    await reveal(tester, find.byKey(const Key('progress-link')));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the home suggestion follows games already played', (
    tester,
  ) async {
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
          for (final kind in [
            DailyKind.finish,
            DailyKind.who,
            DailyKind.scramble,
            DailyKind.evidence,
            DailyKind.who,
          ])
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

    expect(
      tester.widget<Text>(find.byKey(const Key('suggestion-title'))).data,
      'Who Am I?',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('trail-step'))).data,
      'You have not tried this one yet.',
    );
    expect(
      find.text('Daily Bible Five · Finished for today'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('open-case')), findsNothing);
    await tester.enterText(find.byKey(const Key('game-search')), 'Who Am I');
    await tester.pumpAndSettle();
    await reveal(tester, find.byKey(const Key('who-am-i')));
    expect(find.byKey(const Key('who-am-i')), findsOneWidget);
    expect(find.byKey(const Key('play-now')), findsNothing);
    expect(find.byKey(const Key('shelf-recall')), findsNothing);
    expect(
      tester
          .widget<SingleChildScrollView>(find.byKey(const Key('shelf-people')))
          .scrollDirection,
      Axis.horizontal,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('category shelves stay on screen together', (tester) async {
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

    expect(find.byKey(const Key('category-bar')), findsNothing);
    expect(find.byKey(const Key('category-$categoryRecall')), findsNothing);
    expect(find.byKey(const Key('category-$allGamesCategory')), findsNothing);

    await reveal(tester, find.byKey(const Key('play-now')));
    expect(find.byKey(const Key('play-now')), findsOneWidget);
    await reveal(tester, find.byKey(const Key('chapter')));
    expect(find.byKey(const Key('chapter')), findsOneWidget);
    await reveal(tester, find.byKey(const Key('connections')));
    expect(find.byKey(const Key('connections')), findsOneWidget);
    await reveal(tester, find.byKey(const Key('who-am-i')));
    expect(find.byKey(const Key('who-am-i')), findsOneWidget);
    await reveal(tester, find.byKey(const Key('daily-five')));
    expect(find.byKey(const Key('daily-five')), findsOneWidget);
    expect(
      tester
          .widget<SingleChildScrollView>(find.byKey(const Key('shelf-recall')))
          .scrollDirection,
      Axis.horizontal,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a shelf tile opens a start sheet', (tester) async {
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

    expect(find.byKey(const Key('exact-memory')), findsNothing);
    await reveal(tester, find.byKey(const Key('play-now')));
    await tester.tap(find.byKey(const Key('play-now')));
    await tester.pumpAndSettle();
    expect(
      find.text('Fill the missing words, then read the verse.'),
      findsOneWidget,
    );
    expect(find.text('Play now'), findsOneWidget);
    expect(find.byKey(const Key('exact-memory')), findsOneWidget);
    expect(find.byKey(const Key('play-now')), findsOneWidget);
    expect(find.byType(BottomSheet), findsOneWidget);
    await confirmGameSheet(tester, 'play-now');
    await chooseAll(tester);
    expect(find.byKey(const Key('reference')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('theme trail answers and pauses on a small phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final local =
        LocalRoundPack.fromJsonString(
          File('assets/packs/remaining_p1_v1.json').readAsStringSync(),
        ).merge(
          LocalRoundPack.fromJsonString(
            File('assets/packs/local_p2_v1.json').readAsStringSync(),
          ),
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
    await startListedGame(tester, 'theme-trail');
    expect(find.textContaining('does not decide a doctrine'), findsWidgets);
    await tester.tap(find.byKey(const Key('local-choice-0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('local-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('local-result')), findsOneWidget);
    expect(find.byKey(const Key('local-continue')), findsOneWidget);
    await tester.tap(find.byKey(const Key('local-pause')));
    await tester.pumpAndSettle();
    await reveal(tester, find.byKey(const Key('theme-trail-resume')));
    expect(find.byKey(const Key('theme-trail-resume')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the detective picture fits a small phone', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final local =
        LocalRoundPack.fromJsonString(
              File('assets/packs/remaining_p1_v1.json').readAsStringSync(),
            )
            .merge(
              LocalRoundPack.fromJsonString(
                File('assets/packs/local_p2_v1.json').readAsStringSync(),
              ),
            )
            .merge(
              LocalRoundPack.fromJsonString(
                File('assets/packs/draft_scenes_v1.json').readAsStringSync(),
              ),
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
    await startListedGame(tester, 'bible-detective');
    expect(find.byKey(const Key('scene-image')), findsOneWidget);
    expect(find.byKey(const Key('hotspot-h1')), findsOneWidget);
    expect(find.byKey(const Key('hotspot-h2')), findsOneWidget);
    expect(find.byKey(const Key('object-h1')), findsOneWidget);
    expect(find.text('Illustration'), findsOneWidget);
    final image = tester.getRect(find.byKey(const Key('scene-image')));
    expect(image.width, lessThanOrEqualTo(360));
    expect(image.height, greaterThanOrEqualTo(48));
    await tester.drag(find.byType(ListView).first, const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('object-h1')));
    await tester.pump();
    expect(find.byKey(const Key('clue-h1')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
