import 'dart:io';

import 'package:bible_games/app/providers.dart';
import 'package:bible_games/features/gameplay/domain/chapter_challenge.dart';
import 'package:bible_games/features/gameplay/domain/connections.dart';
import 'package:bible_games/features/gameplay/domain/finish_the_verse.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:bible_games/design_system/choice_tile.dart';
import 'package:bible_games/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'reveal.dart';

/// A seed whose first board fits the small-phone walk-through below; the pack has 30+ boards now.
const connectionsSeed = 4;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final finish = FinishTheVersePack.fromJsonString(
    File('assets/packs/finish_the_verse_v1.json').readAsStringSync(),
  );
  final connections = ConnectionsPack.fromJsonString(
    File('assets/packs/bible_connections_v1.json').readAsStringSync(),
  );
  final chapter = ChapterPack.fromJsonString(
    File('assets/packs/who_knows_the_chapter_v1.json').readAsStringSync(),
  );

  testWidgets('connections and the chapter fit a small phone', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          packProvider.overrideWithValue(finish),
          connectionsPackProvider.overrideWithValue(connections),
          chapterPackProvider.overrideWithValue(chapter),
          progressStoreProvider.overrideWithValue(MemoryProgressStore()..namedSeeds[connectionsGameId] = connectionsSeed),
        ],
        child: const BibleGamesApp(),
      ),
    );
    await tester.pumpAndSettle();

    await startListedGame(tester, 'connections');
    final board = connectionsSessionForSeed(connections, connectionsSeed).first;
    final group = board.groups.first;
    expect(find.text(group.label), findsOneWidget);
    expect(find.byKey(const Key('check-groups')), findsOneWidget);
    final button = tester.getRect(find.byKey(const Key('check-groups')));
    expect(button.bottom, lessThanOrEqualTo(640));
    expect(button.height, greaterThanOrEqualTo(48));

    for (final word in group.words) {
      await _tapAboveBar(tester, find.byKey(Key('word-$word')));
      await _tapAboveBar(tester, find.byKey(Key('group-${group.id}')));
    }
    await tester.tap(find.byKey(const Key('check-groups')));
    await tester.pumpAndSettle();
    expect(find.text('Correct'), findsOneWidget);
    expect(find.byKey(Key('group-solved-${group.id}')), findsOneWidget);

    await tester.tap(find.byKey(const Key('connections-pause')));
    await tester.pumpAndSettle();
    await reveal(tester, find.byKey(const Key('connections-resume')));
    expect(find.byKey(const Key('connections-resume')), findsOneWidget);

    await startListedGame(tester, 'chapter');
    expect(find.byKey(const Key('chapter-open-book')), findsOneWidget);
    expect(find.byKey(const Key('chapter-verse-1')), findsOneWidget);
    final question = chapterForSeed(chapter, 1).questions.first;
    await _tapAboveBar(tester, find.widgetWithText(ChoiceTile, question.answer));
    await tester.tap(find.byKey(const Key('submit-chapter')));
    await tester.pumpAndSettle();
    expect(find.text('Correct'), findsOneWidget);
    expect(find.textContaining(question.evidence.text), findsWidgets);
    expect(
      tester.getRect(find.byKey(const Key('chapter-continue'))).bottom,
      lessThanOrEqualTo(640),
    );

    await tester.tap(find.byKey(const Key('chapter-pause')));
    await tester.pumpAndSettle();
    await reveal(tester, find.byKey(const Key('chapter-resume')));
    expect(find.byKey(const Key('chapter-resume')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _tapAboveBar(WidgetTester tester, Finder finder) async {
  await reveal(tester, finder);
  final rect = tester.getRect(finder);
  if (rect.center.dy > 540) {
    await tester.drag(
      find.byType(ListView).first,
      Offset(0, 540 - rect.center.dy),
    );
    await tester.pumpAndSettle();
  }
  await tester.tap(finder);
  await tester.pump();
}
