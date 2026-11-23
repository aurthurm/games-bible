import 'dart:io';

import 'package:bible_games/app/feature_flags.dart';
import 'package:bible_games/app/providers.dart';
import 'package:bible_games/features/gameplay/domain/finish_the_verse.dart';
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

  test('blocked features stay off', () {
    expect(FeatureFlags.multiplayer, isFalse);
    expect(FeatureFlags.backendSync, isFalse);
    expect(FeatureFlags.subscriptions, isFalse);
    expect(FeatureFlags.diamondsGiftsPayouts, isFalse);
    expect(FeatureFlags.aiScripture, isFalse);
    expect(FeatureFlags.childSocial, isFalse);
    expect(FeatureFlags.publicDistribution, isFalse);
  });

  testWidgets('a guest answers, reads the verse, and resumes', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = MemoryProgressStore();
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

    expect(find.text('Play now'), findsOneWidget);
    expect(find.text('A short mix of the four games.'), findsOneWidget);
    await reveal(tester, find.textContaining('Public release is off'));
    expect(find.textContaining('Public release is off'), findsOneWidget);
    await reveal(tester, find.byKey(const Key('play-now')));
    await tester.tap(find.byKey(const Key('play-now')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('reference')), findsOneWidget);
    expect(find.text('Genesis 1:1'), findsOneWidget);
    await tester.tap(find.byKey(const Key('submit-answer')));
    await tester.pump();
    expect(find.byKey(const Key('validation-message')), findsOneWidget);
    expect(find.byKey(const Key('verse-reveal')), findsNothing);

    await tester.tap(find.byKey(const Key('option-0-created')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('submit-answer')));
    await tester.pumpAndSettle();
    expect(find.text('Correct'), findsOneWidget);
    expect(find.byKey(const Key('verse-reveal')), findsOneWidget);
    expect(find.textContaining('In the beginning God created the heaven and the earth.'), findsWidgets);

    await tester.tap(find.byKey(const Key('continue')));
    await tester.pumpAndSettle();
    expect(find.text('Philippians 4:13'), findsOneWidget);

    await tester.tap(find.byKey(const Key('pause')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('resume')), findsOneWidget);

    await reveal(tester, find.byKey(const Key('resume')));
    await tester.tap(find.byKey(const Key('resume')));
    await tester.pumpAndSettle();
    expect(find.text('Philippians 4:13'), findsOneWidget);
    expect(await store.totalXp(), 100);
  });

  testWidgets('Play now stays available at large text', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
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
    expect(find.byKey(const Key('play-now')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
