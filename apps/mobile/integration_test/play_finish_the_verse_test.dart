import 'package:bible_games/app/providers.dart';
import 'package:bible_games/features/gameplay/domain/finish_the_verse.dart';
import 'package:bible_games/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/reveal.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('guest answers a bundled verse and reads the source text', (
    tester,
  ) async {
    await app.main();
    await tester.pumpAndSettle();
    final pack = await loadBundledPack();

    expect(find.text('Bible Games'), findsWidgets);
    await reveal(tester, find.byKey(const Key('play-now')));
    await tester.tap(find.byKey(const Key('play-now')));
    await tester.pumpAndSettle();
    await confirmGameSheet(tester, 'play-now');

    final reference = tester
        .widget<Text>(find.byKey(const Key('reference')))
        .data!;
    final question = pack.items.firstWhere(
      (item) =>
          item.reference == reference &&
          item.kind == PromptKind.selectOne &&
          !item.withdrawn,
    );
    await tester.tap(find.byKey(const Key('submit-answer')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('validation-message')), findsOneWidget);
    expect(find.byKey(const Key('verse-reveal')), findsNothing);

    await tester.tap(
      find.byKey(Key('option-0-${question.blanks.single.answer}')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('submit-answer')));
    await tester.pumpAndSettle();

    expect(find.text('Correct'), findsOneWidget);
    expect(find.textContaining(question.text), findsWidgets);
    await tester.tap(find.byKey(const Key('evidence')));
    await tester.pumpAndSettle();
    expect(find.text(question.verseId), findsOneWidget);
  });
}
