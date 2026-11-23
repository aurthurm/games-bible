import 'dart:io';

import 'package:bible_games/app/providers.dart';
import 'package:bible_games/features/gameplay/domain/finish_the_verse.dart';
import 'package:bible_games/features/gameplay/domain/name_that_book.dart';
import 'package:bible_games/features/gameplay/domain/who_said_it.dart';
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
  final said = WhoSaidPack.fromJsonString(File('assets/packs/who_said_it_v1.json').readAsStringSync());
  final books = NameThatBookPack.fromJsonString(File('assets/packs/name_that_book_v1.json').readAsStringSync());

  testWidgets('who said it and name that book fit a small phone', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          packProvider.overrideWithValue(finish),
          whoSaidPackProvider.overrideWithValue(said),
          nameThatBookPackProvider.overrideWithValue(books),
          progressStoreProvider.overrideWithValue(MemoryProgressStore()),
        ],
        child: const BibleGamesApp(),
      ),
    );
    await tester.pumpAndSettle();

    await reveal(tester, find.byKey(const Key('who-said-it')));
    await tester.tap(find.byKey(const Key('who-said-it')));
    await tester.pumpAndSettle();
    final saying = whoSaidSessionForSeed(said, 1).first;
    expect(find.text(saying.quotation), findsOneWidget);
    expect(find.text(saying.answer), findsOneWidget);
    expect(find.text(saying.evidence.text), findsNothing);
    expect(tester.getRect(find.byKey(const Key('submit-who-said'))).bottom, lessThanOrEqualTo(640));
    await _tapAboveBar(tester, find.byKey(Key('speaker-${saying.options.indexOf(saying.answer)}')));
    await tester.tap(find.byKey(const Key('submit-who-said')));
    await tester.pumpAndSettle();
    expect(find.text('Correct'), findsOneWidget);
    expect(find.textContaining(saying.evidence.text), findsOneWidget);
    await tester.tap(find.byKey(const Key('who-said-pause')));
    await tester.pumpAndSettle();
    await reveal(tester, find.byKey(const Key('who-said-resume')));

    await reveal(tester, find.byKey(const Key('name-that-book')));
    await tester.tap(find.byKey(const Key('name-that-book')));
    await tester.pumpAndSettle();
    final book = nameThatBookSessionForSeed(books, 1).first;
    expect(find.text(book.quotation), findsOneWidget);
    expect(find.text(book.evidence.reference), findsNothing);
    expect(tester.getRect(find.byKey(const Key('submit-book'))).bottom, lessThanOrEqualTo(640));
    await _tapAboveBar(tester, find.byKey(Key('book-${book.options.indexOf(book.answer)}')));
    await tester.tap(find.byKey(const Key('submit-book')));
    await tester.pumpAndSettle();
    expect(find.text('Correct'), findsOneWidget);
    expect(find.text(book.evidence.reference), findsOneWidget);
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
