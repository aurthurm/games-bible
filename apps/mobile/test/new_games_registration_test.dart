import 'dart:io';

import 'package:bible_games/app/providers.dart';
import 'package:bible_games/features/gameplay/domain/finish_the_verse.dart';
import 'package:bible_games/features/gameplay/domain/heads_up.dart';
import 'package:bible_games/features/gameplay/domain/map_explorer.dart';
import 'package:bible_games/features/gameplay/presentation/heads_up_screen.dart';
import 'package:bible_games/features/gameplay/presentation/map_explorer_screen.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:bible_games/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'reveal.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final pack = FinishTheVersePack.fromJsonString(File('assets/packs/finish_the_verse_v1.json').readAsStringSync());

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          packProvider.overrideWithValue(pack),
          progressStoreProvider.overrideWithValue(MemoryProgressStore()),
        ],
        child: const BibleGamesApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Map Explorer is on the shelves and opens from the home screen', (tester) async {
    await open(tester);
    await startListedGame(tester, mapExplorerGameId);
    expect(find.byType(MapExplorerScreen), findsOneWidget);
    expect(find.textContaining('Where is'), findsWidgets);
  });

  testWidgets('Heads Up is on the shelves and opens from the home screen', (tester) async {
    await open(tester);
    await startListedGame(tester, headsUpGameId);
    expect(find.byType(HeadsUpScreen), findsOneWidget);
  });
}
