import 'dart:io';

import 'package:bible_games/app/providers.dart';
import 'package:bible_games/features/gameplay/application/daily_five_session.dart';
import 'package:bible_games/features/gameplay/domain/connections.dart';
import 'package:bible_games/features/gameplay/domain/daily_five.dart';
import 'package:bible_games/features/gameplay/domain/finish_the_verse.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:bible_games/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final pack = FinishTheVersePack.fromJsonString(
    File('assets/packs/finish_the_verse_v1.json').readAsStringSync(),
  );
  final connections = ConnectionsPack.fromJsonString(
    File('assets/packs/bible_connections_v1.json').readAsStringSync(),
  );
  const today = '2026-11-28';

  DailyTrail trail({required String date, required bool completed}) {
    return DailyTrail(
      date: date,
      seed: 1,
      steps: [
        for (final kind in [DailyKind.finish, DailyKind.who])
          DailyStep(
            kind: kind,
            itemId: kind.name,
            title: kind.name,
            done: completed,
            correct: completed,
            xpGranted: completed ? 10 : 0,
          ),
      ],
      index: completed ? 2 : 0,
      completed: completed,
    );
  }

  Future<void> open(WidgetTester tester, MemoryProgressStore store) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dailyDateProvider.overrideWithValue(today),
          packProvider.overrideWithValue(pack),
          connectionsPackProvider.overrideWithValue(connections),
          progressStoreProvider.overrideWithValue(store),
        ],
        child: const BibleGamesApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  String title(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('suggestion-title'))).data!;

  testWidgets('an open round is offered to continue ahead of Daily Five', (tester) async {
    final store = MemoryProgressStore();
    await store.saveCheckpoint(
      const SessionCheckpoint(
        seed: 1,
        exactMemory: false,
        questionIds: ['gen-1-1-created'],
        index: 0,
        hintUsed: false,
        responses: {},
        pending: null,
        sessionXp: 0,
        completed: false,
        rounds: [],
      ),
    );
    await open(tester, store);

    expect(title(tester), 'Finish the Verse');
    expect(find.text('This round is still open.'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Continue'), findsOneWidget);
    expect(find.text('Daily Bible Five · Step 1 of 5 · Finish the Verse'), findsOneWidget);
  });

  testWidgets('a finished Daily Five hands the card to the least played game and stays reachable', (tester) async {
    final store = MemoryProgressStore();
    await store.saveGameCheckpoint(dailyFiveGameId, trail(date: today, completed: true).encode());
    await store.recordPlay(gameId: finishTheVerseGameId, xp: 100);
    await open(tester, store);

    expect(title(tester), 'Who Am I?');
    expect(find.byKey(const Key('daily-link')), findsOneWidget);
    expect(find.text('Daily Bible Five · Finished for today'), findsOneWidget);

    await tester.tap(find.byKey(const Key('daily-link')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('daily-complete')), findsOneWidget);
  });

  testWidgets("yesterday's finished trail is not shown as finished today", (tester) async {
    final store = MemoryProgressStore();
    await store.saveGameCheckpoint(dailyFiveGameId, trail(date: '2026-11-27', completed: true).encode());
    await open(tester, store);

    expect(title(tester), 'Daily Bible Five');
    expect(tester.widget<Text>(find.byKey(const Key('trail-step'))).data, 'Step 1 of 5 · Finish the Verse');
    expect(find.byKey(const Key('daily-link')), findsNothing);
  });
}
