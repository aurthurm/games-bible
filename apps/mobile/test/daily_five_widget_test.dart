import 'dart:io';

import 'package:bible_games/app/providers.dart';
import 'package:bible_games/features/gameplay/application/daily_five_session.dart';
import 'package:bible_games/features/gameplay/domain/daily_five.dart';
import 'package:bible_games/features/gameplay/domain/connections.dart';
import 'package:bible_games/features/gameplay/domain/find_the_evidence.dart';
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

  const date = '2026-11-22';
  final finish = FinishTheVersePack.fromJsonString(
    File('assets/packs/finish_the_verse_v1.json').readAsStringSync(),
  );
  final who = WhoAmIPack.fromJsonString(
    File('assets/packs/who_am_i_v1.json').readAsStringSync(),
  );
  final scramble = VerseScramblePack.fromJsonString(
    File('assets/packs/verse_scramble_v1.json').readAsStringSync(),
  );
  final evidence = FindTheEvidencePack.fromJsonString(
    File('assets/packs/find_the_evidence_v1.json').readAsStringSync(),
  );

  final connections = ConnectionsPack.fromJsonString(
    File('assets/packs/bible_connections_v1.json').readAsStringSync(),
  );

  testWidgets('today opens Finish the Verse and returns to the trail', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final trail = buildDailyTrail(
      date: date,
      finish: finish,
      who: who,
      scramble: scramble,
      evidence: evidence,
    );
    final question = finish.tryById(trail.steps.first.itemId)!;
    final store = MemoryProgressStore();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dailyDateProvider.overrideWithValue(date),
          packProvider.overrideWithValue(finish),
          whoPackProvider.overrideWithValue(who),
          scramblePackProvider.overrideWithValue(scramble),
          evidencePackProvider.overrideWithValue(evidence),
          connectionsPackProvider.overrideWithValue(connections),
          progressStoreProvider.overrideWithValue(store),
        ],
        child: const BibleGamesApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('daily-five')));
    await tester.tap(find.byKey(const Key('daily-five')));
    await tester.pumpAndSettle();
    await confirmGameSheet(tester, 'daily-five');

    expect(find.text(date), findsOneWidget);
    expect(find.text('Finish the Verse'), findsWidgets);
    expect(
      find.textContaining('A missed day is replaced by today.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('daily-play')));
    await tester.pumpAndSettle();

    expect(find.text(question.reference), findsOneWidget);
    final option = find.byKey(Key('option-0-${question.blanks.single.answer}'));
    await tester.ensureVisible(option);
    await tester.tap(option);
    await tester.pump();
    await tester.tap(find.byKey(const Key('submit-answer')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('daily-return')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('daily-done-0')), findsOneWidget);
    expect(find.text('Play step 2'), findsOneWidget);
    expect(await store.totalXp(), 100);
    expect(await store.loadCheckpoint(), isNull);
  });
}
