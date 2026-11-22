import 'dart:io';

import 'package:bible_games/app/providers.dart';
import 'package:bible_games/features/gameplay/domain/finish_the_verse.dart';
import 'package:bible_games/features/gameplay/domain/verse_scramble.dart';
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
  final scramblePack = VerseScramblePack.fromJsonString(
    File('assets/packs/verse_scramble_v1.json').readAsStringSync(),
  );

  testWidgets('a guest orders the tiles and then reads the verse', (tester) async {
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
          scramblePackProvider.overrideWithValue(scramblePack),
          progressStoreProvider.overrideWithValue(store),
        ],
        child: const BibleGamesApp(),
      ),
    );
    await tester.pumpAndSettle();

    final verse = scrambleSessionForSeed(scramblePack, 1).first;
    expect(find.text(verse.text), findsNothing);
    await reveal(tester, find.byKey(const Key('verse-scramble')));
    await tester.tap(find.byKey(const Key('verse-scramble')));
    await tester.pumpAndSettle();
    expect(find.text(verse.text), findsNothing);

    for (final token in verse.tokens) {
      final tile = find.byKey(Key('tile-${token.id}'));
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      await tester.pump();
    }
    await tester.tap(find.byKey(const Key('submit-scramble')));
    await tester.pumpAndSettle();

    expect(find.text('Correct'), findsOneWidget);
    expect(find.text(verse.text), findsOneWidget);
    expect(find.text(verse.verseId), findsOneWidget);
    expect(await store.totalXp(), 100);
  });
}
