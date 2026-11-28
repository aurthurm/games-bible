import 'dart:convert';
import 'dart:io';

import 'package:bible_games/app/providers.dart';
import 'package:bible_games/app/router.dart';
import 'package:bible_games/features/gameplay/application/who_said_it_session.dart';
import 'package:bible_games/features/gameplay/domain/finish_the_verse.dart';
import 'package:bible_games/features/gameplay/domain/who_said_it.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:bible_games/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final pack = FinishTheVersePack.fromJsonString(
    File('assets/packs/finish_the_verse_v1.json').readAsStringSync(),
  );

  final said = WhoSaidPack.fromJsonString(
    File('assets/packs/who_said_it_v1.json').readAsStringSync(),
  );

  testWidgets('system Back mid-game saves the round and returns home', (tester) async {
    final store = MemoryProgressStore();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          packProvider.overrideWithValue(pack),
          whoSaidPackProvider.overrideWithValue(said),
          progressStoreProvider.overrideWithValue(store),
        ],
        child: const BibleGamesApp(),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(tester.element(find.byType(BibleGamesApp)));
    await container.read(whoSaidControllerProvider.notifier).startNew();
    container.read(routerProvider).go('/who-said-it');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('who-said-quotation')), findsOneWidget);
    await tester.tap(find.byKey(const Key('speaker-0')));
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('home-list')), findsOneWidget);
    expect(find.byKey(const Key('who-said-quotation')), findsNothing);
    final saved = jsonDecode((await store.loadGameCheckpoint(whoSaidItGameId))!) as Map<String, Object?>;
    expect(saved['selected'], container.read(whoSaidControllerProvider).selected);
    expect(saved['selected'], isNotNull);
  });
}
