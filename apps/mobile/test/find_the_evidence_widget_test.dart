import 'dart:io';

import 'package:bible_games/app/providers.dart';
import 'package:bible_games/features/gameplay/domain/find_the_evidence.dart';
import 'package:bible_games/features/gameplay/domain/finish_the_verse.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:bible_games/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final versePack = FinishTheVersePack.fromJsonString(
    File('assets/packs/finish_the_verse_v1.json').readAsStringSync(),
  );
  final evidencePack = FindTheEvidencePack.fromJsonString(
    File('assets/packs/find_the_evidence_v1.json').readAsStringSync(),
  );

  testWidgets('a guest chooses the supporting passage and sees the span', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = MemoryProgressStore();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          packProvider.overrideWithValue(versePack),
          evidencePackProvider.overrideWithValue(evidencePack),
          progressStoreProvider.overrideWithValue(store),
        ],
        child: const BibleGamesApp(),
      ),
    );
    await tester.pumpAndSettle();

    final item = evidenceSessionForSeed(evidencePack, 1).first;
    expect(find.byKey(const Key('evidence-span')), findsNothing);
    await tester.scrollUntilVisible(find.byKey(const Key('find-the-evidence')), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(const Key('find-the-evidence')));
    await tester.pumpAndSettle();

    expect(find.text(item.claim), findsOneWidget);
    expect(find.byKey(const Key('evidence-span')), findsNothing);
    final passage = find.byKey(Key('passage-${item.correctPassageId}'));
    await tester.scrollUntilVisible(passage, 200);
    await tester.tap(passage);
    await tester.pump();
    expect(find.text('Chosen'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('submit-evidence')));
    await tester.tap(find.byKey(const Key('submit-evidence')));
    await tester.pumpAndSettle();
    expect(find.text('Correct'), findsOneWidget);
    expect(find.text('Supporting words: ${item.correct.span}'), findsOneWidget);
    expect(find.text(item.correct.verseId), findsWidgets);
    expect(await store.totalXp(), 100);
  });
}
