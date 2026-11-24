import 'dart:io';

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

  testWidgets(
    'home review replays a miss and results keep the practice wording',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final store = MemoryProgressStore();
      await store.recordAttempt(
        questionId: 'gen-1-1-created',
        gameId: finishTheVerseGameId,
        correct: false,
        hintUsed: false,
      );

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
        'Review',
      );
      expect(find.text('1 verse is waiting for another try.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('suggestion-play')));
      await tester.pumpAndSettle();

      expect(find.text('Genesis 1:1'), findsOneWidget);
      expect(find.byKey(const Key('teaching-line')), findsNothing);
      await tester.tap(find.byKey(const Key('option-0-imagined')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('submit-answer')));
      await tester.pumpAndSettle();
      expect(find.text('Not quite'), findsOneWidget);
      expect(
        find.textContaining(
          'In the beginning God created the heaven and the earth.',
        ),
        findsWidgets,
      );
      expect(
        find.text(
          'This verse says that in the beginning God created the heaven and the earth.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('continue')));
      await tester.pumpAndSettle();

      expect(find.text('0 clean recalls'), findsOneWidget);
      expect(find.text('Genesis 1:1'), findsWidgets);
      expect(find.text('Review these'), findsOneWidget);
      expect(find.text('Play again in the same book'), findsOneWidget);
      expect(find.text('All'), findsWidgets);
      expect(find.textContaining('paying cannot change it'), findsOneWidget);

      await tester.tap(find.byKey(const Key('play-again')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('book-all')), findsNothing);
      expect(find.byKey(const Key('reference')), findsOneWidget);
    },
  );

  testWidgets('Finish the Verse can start inside John', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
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

    await startListedGame(tester, 'play-now');
    expect(find.byKey(const Key('book-all')), findsOneWidget);
    expect(find.byKey(const Key('book-John')), findsOneWidget);
    await tester.tap(find.byKey(const Key('book-John')));
    await tester.pumpAndSettle();

    final dealt = sessionForSeed(pack, 1, book: 'John').first;
    expect(find.text(dealt.reference), findsOneWidget);
    expect(dealt.book, 'John');
  });
}
