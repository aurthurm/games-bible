import 'dart:io';

import 'package:bible_games/app/providers.dart';
import 'package:bible_games/features/gameplay/domain/finish_the_verse.dart';
import 'package:bible_games/features/gameplay/domain/who_am_i.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:bible_games/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'reveal.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final versePack = FinishTheVersePack.fromJsonString(
    File('assets/packs/finish_the_verse_v1.json').readAsStringSync(),
  );
  final whoPack = WhoAmIPack.fromJsonString(
    File('assets/packs/who_am_i_v1.json').readAsStringSync(),
  );

  testWidgets('a guest names the person and then reads the verse', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = MemoryProgressStore();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          packProvider.overrideWithValue(versePack),
          whoPackProvider.overrideWithValue(whoPack),
          progressStoreProvider.overrideWithValue(store),
        ],
        child: const BibleGamesApp(),
      ),
    );
    await tester.pumpAndSettle();

    final person = whoSessionForSeed(whoPack, 1).first;
    expect(find.text(person.identity), findsNothing);
    await reveal(tester, find.byKey(const Key('who-am-i')));
    await tester.tap(find.byKey(const Key('who-am-i')));
    await tester.pumpAndSettle();

    expect(find.text(person.clues.first.text), findsOneWidget);
    expect(find.text(person.identity), findsNothing);
    expect(find.text(person.clues.first.evidence), findsNothing);

    await tester.enterText(find.byKey(const Key('guess-field')), person.identity);
    await tester.tap(find.byKey(const Key('submit-guess')));
    await tester.pumpAndSettle();

    expect(find.text('Correct'), findsOneWidget);
    expect(find.text(person.identity), findsWidgets);
    expect(find.text(person.clues.first.evidence), findsOneWidget);
    expect(await store.totalXp(), 100);
  });
}
