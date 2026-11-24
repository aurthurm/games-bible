import 'package:bible_games/app/providers.dart';
import 'package:bible_games/features/gameplay/domain/daily_five.dart';
import 'package:bible_games/features/gameplay/domain/find_the_evidence.dart';
import 'package:bible_games/features/gameplay/domain/finish_the_verse.dart';
import 'package:bible_games/features/gameplay/domain/verse_scramble.dart';
import 'package:bible_games/features/gameplay/domain/who_am_i.dart';
import 'package:bible_games/main.dart' as app;
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/reveal.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('small phone plays every P0 mode', (tester) async {
    final finish = await loadBundledPack();
    final who = await loadWhoAmIPack();
    final scramble = await loadVerseScramblePack();
    final evidence = await loadFindTheEvidencePack();

    await app.main();
    await tester.pumpAndSettle();
    debugPrint('SHOT home');
    await tester.pump(const Duration(milliseconds: 600));

    final verse = sessionForSeed(finish, 1).first;
    await reveal(tester, find.byKey(const Key('play-now')));
    await tester.tap(find.byKey(const Key('play-now')));
    await tester.pumpAndSettle();
    await confirmGameSheet(tester, 'play-now');
    debugPrint('SHOT finish');
    await tester.pump(const Duration(milliseconds: 400));
    await _answerFinish(tester, verse);
    expect(find.textContaining(verse.text), findsWidgets);
    await tester.tap(find.byKey(const Key('pause')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('resume')), findsOneWidget);
    debugPrint('SHOT finish-home-resume');
    await tester.pump(const Duration(milliseconds: 400));
    await reveal(tester, find.byKey(const Key('resume')));
    await tester.tap(find.byKey(const Key('resume')));
    await tester.pumpAndSettle();
    await confirmGameSheet(tester, 'resume');
    expect(find.text(verse.reference), findsOneWidget);
    await tester.tap(find.byKey(const Key('pause')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final person = whoSessionForSeed(who, 1).first;
    await reveal(tester, find.byKey(const Key('who-am-i')));
    await tester.tap(find.byKey(const Key('who-am-i')));
    await tester.pumpAndSettle();
    await confirmGameSheet(tester, 'who-am-i');
    debugPrint('SHOT who-clue');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(
      find.byKey(const Key('guess-field')),
      person.identity,
    );
    await tester.tap(find.byKey(const Key('submit-guess')));
    await tester.pumpAndSettle();
    expect(find.text('Correct'), findsOneWidget);
    await tester.tap(find.byKey(const Key('who-pause')));
    await tester.pumpAndSettle();
    await reveal(tester, find.byKey(const Key('who-resume')));
    await tester.tap(find.byKey(const Key('who-resume')));
    await tester.pumpAndSettle();
    await confirmGameSheet(tester, 'who-resume');
    expect(find.text(person.identity), findsWidgets);
    await tester.tap(find.byKey(const Key('who-pause')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final scrambled = scrambleSessionForSeed(scramble, 1).first;
    await reveal(tester, find.byKey(const Key('verse-scramble')));
    await tester.tap(find.byKey(const Key('verse-scramble')));
    await tester.pumpAndSettle();
    await confirmGameSheet(tester, 'verse-scramble');
    debugPrint('SHOT scramble');
    await tester.pump(const Duration(milliseconds: 400));
    for (final token in scrambled.tokens) {
      final tile = find.byKey(Key('tile-${token.id}'));
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      await tester.pump();
    }
    await tester.tap(find.byKey(const Key('submit-scramble')));
    await tester.pumpAndSettle();
    expect(find.text(scrambled.text), findsOneWidget);
    await tester.tap(find.byKey(const Key('scramble-pause')));
    await tester.pumpAndSettle();
    await reveal(tester, find.byKey(const Key('scramble-resume')));
    await tester.tap(find.byKey(const Key('scramble-resume')));
    await tester.pumpAndSettle();
    await confirmGameSheet(tester, 'scramble-resume');
    expect(find.text(scrambled.reference), findsOneWidget);
    await tester.tap(find.byKey(const Key('scramble-pause')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final claim = evidenceSessionForSeed(evidence, 1).first;
    await reveal(tester, find.byKey(const Key('find-the-evidence')));
    await tester.tap(find.byKey(const Key('find-the-evidence')));
    await tester.pumpAndSettle();
    await confirmGameSheet(tester, 'find-the-evidence');
    debugPrint('SHOT evidence');
    await tester.pump(const Duration(milliseconds: 400));
    final passage = find.byKey(Key('passage-${claim.correctPassageId}'));
    await tester.scrollUntilVisible(passage, 200);
    await tester.tap(passage);
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('submit-evidence')));
    await tester.tap(find.byKey(const Key('submit-evidence')));
    await tester.pumpAndSettle();
    expect(
      find.text('Supporting words: ${claim.correct.span}'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('evidence-pause')));
    await tester.pumpAndSettle();
    await reveal(tester, find.byKey(const Key('evidence-resume')));
    await tester.tap(find.byKey(const Key('evidence-resume')));
    await tester.pumpAndSettle();
    await confirmGameSheet(tester, 'evidence-resume');
    expect(find.text(claim.claim), findsOneWidget);
    await tester.tap(find.byKey(const Key('evidence-pause')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final daily = buildDailyTrail(
      date: isoDate(DateTime.now()),
      finish: finish,
      who: who,
      scramble: scramble,
      evidence: evidence,
    );
    final dailyQuestion = finish.tryById(daily.steps.first.itemId)!;
    await reveal(tester, find.byKey(const Key('daily-five')));
    await tester.tap(find.byKey(const Key('daily-five')));
    await tester.pumpAndSettle();
    await confirmGameSheet(tester, 'daily-five');
    debugPrint('SHOT daily');
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('not for sale'), findsOneWidget);
    await tester.tap(find.byKey(const Key('daily-play')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pause')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('daily-play')), findsOneWidget);
    await tester.tap(find.byKey(const Key('daily-play')));
    await tester.pumpAndSettle();
    await _answerFinish(tester, dailyQuestion);
    await tester.tap(find.byKey(const Key('daily-return')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('daily-done-0')), findsOneWidget);
    expect(find.text('Play step 2'), findsOneWidget);
    debugPrint('SHOT daily-returned');
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
  });
}

Future<void> _answerFinish(WidgetTester tester, VerseQuestion question) async {
  if (question.kind == PromptKind.typedRecall) {
    await tester.enterText(
      find.byKey(const Key('typed-answer')),
      question.blanks.single.answer,
    );
  } else {
    for (final blank in question.blanks) {
      final option = find.byKey(Key('option-${blank.index}-${blank.answer}'));
      await tester.ensureVisible(option);
      await tester.tap(option);
      await tester.pump();
    }
  }
  await tester.ensureVisible(find.byKey(const Key('submit-answer')));
  await tester.tap(find.byKey(const Key('submit-answer')));
  await tester.pumpAndSettle();
  expect(find.text('Correct'), findsWidgets);
  debugPrint('SHOT finish-answered');
  await tester.pump(const Duration(milliseconds: 400));
}
