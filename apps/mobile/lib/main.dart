import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/providers.dart';
import 'app/router.dart';
import 'design_system/bible_theme.dart';
import 'features/home/game_shelves.dart';
import 'features/progress/progress_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureDatabaseFactory();
  try {
    final pack = await loadBundledPack();
    final whoPack = await loadWhoAmIPack();
    final scramblePack = await loadVerseScramblePack();
    final evidencePack = await loadFindTheEvidencePack();
    final connectionsPack = await loadConnectionsPack();
    final chapterPack = await loadChapterPack();
    final whoSaidPack = await loadWhoSaidPack();
    final nameThatBookPack = await loadNameThatBookPack();
    final localRoundPack = await loadLocalRoundPack();
    final store = await SqliteProgressStore.openDefault();
    runApp(
      ProviderScope(
        overrides: [
          packProvider.overrideWithValue(pack),
          whoPackProvider.overrideWithValue(whoPack),
          scramblePackProvider.overrideWithValue(scramblePack),
          evidencePackProvider.overrideWithValue(evidencePack),
          connectionsPackProvider.overrideWithValue(connectionsPack),
          chapterPackProvider.overrideWithValue(chapterPack),
          whoSaidPackProvider.overrideWithValue(whoSaidPack),
          nameThatBookPackProvider.overrideWithValue(nameThatBookPack),
          localRoundPackProvider.overrideWithValue(localRoundPack),
          questionCountsProvider.overrideWithValue(
            questionCounts(
              finish: pack,
              who: whoPack,
              scramble: scramblePack,
              evidence: evidencePack,
              connections: connectionsPack,
              chapter: chapterPack,
              whoSaid: whoSaidPack,
              books: nameThatBookPack,
              local: localRoundPack,
            ),
          ),
          progressStoreProvider.overrideWithValue(store),
        ],
        child: const BibleGamesApp(),
      ),
    );
  } catch (error) {
    runApp(StartupErrorApp(message: '$error'));
  }
}

class BibleGamesApp extends ConsumerWidget {
  const BibleGamesApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Bible Games',
      theme: bibleTheme(),
      routerConfig: ref.watch(routerProvider),
      debugShowCheckedModeBanner: false,
    );
  }
}

class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: bibleTheme(),
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Bible Games could not start', style: TextStyle(fontSize: 24)),
                const SizedBox(height: 12),
                Text(message),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
