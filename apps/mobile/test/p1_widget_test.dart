import 'dart:io';

import 'package:bible_games/app/providers.dart';
import 'package:bible_games/features/gameplay/domain/chapter_challenge.dart';
import 'package:bible_games/features/gameplay/domain/connections.dart';
import 'package:bible_games/features/gameplay/domain/finish_the_verse.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:bible_games/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'reveal.dart';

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
          progressStoreProvider.overrideWithValue(MemoryProgressStore()),
        ],
        child: const BibleGamesApp(),
      ),
    );
    await tester.pumpAndSettle();

    await reveal(tester, find.byKey(const Key('connections')));
    await tester.tap(find.byKey(const Key('connections')));
    await tester.pumpAndSettle();
    final board = connectionsSessionForSeed(connections, 1).first;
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

    await reveal(tester, find.byKey(const Key('chapter')));
    await tester.tap(find.byKey(const Key('chapter')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chapter-open-book')), findsOneWidget);
    expect(find.byKey(const Key('chapter-verse-1')), findsOneWidget);
    final question = chapter.tryById('psa-23')!.questions.first;
    final choice = question.options.indexOf(question.answer);
    await _tapAboveBar(tester, find.byKey(Key('choice-$choice')));
    await tester.tap(find.byKey(const Key('submit-chapter')));
    await tester.pumpAndSettle();
    expect(find.text('Correct'), findsOneWidget);
    expect(find.textContaining(question.evidence.text), findsWidgets);
    expect(tester.getRect(find.byKey(const Key('chapter-continue'))).bottom, lessThanOrEqualTo(640));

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
    await tester.drag(find.byType(ListView).first, Offset(0, 540 - rect.center.dy));
    await tester.pumpAndSettle();
  }
  await tester.tap(finder);
  await tester.pump();
}
