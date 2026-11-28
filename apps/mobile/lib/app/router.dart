import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'providers.dart';
import 'safe_back.dart';
import '../features/gameplay/application/chapter_session.dart';
import '../features/gameplay/application/connections_session.dart';
import '../features/gameplay/application/find_the_evidence_session.dart';
import '../features/gameplay/application/local_round_session.dart';
import '../features/gameplay/application/name_that_book_session.dart';
import '../features/gameplay/application/verse_scramble_session.dart';
import '../features/gameplay/application/who_am_i_session.dart';
import '../features/gameplay/application/who_said_it_session.dart';
import '../features/gameplay/presentation/chapter_screen.dart';
import '../features/gameplay/presentation/daily_reference_screen.dart';
import '../features/gameplay/presentation/heads_up_screen.dart';
import '../features/gameplay/presentation/map_explorer_screen.dart';
import '../features/gameplay/presentation/memory_ladder_screen.dart';
import '../features/gameplay/presentation/pair_match_screen.dart';
import '../features/gameplay/presentation/section_guess_screen.dart';
import '../features/gameplay/presentation/local_round_screen.dart';
import '../features/gameplay/presentation/who_said_it_screen.dart';
import '../features/gameplay/presentation/connections_screen.dart';
import '../features/gameplay/presentation/daily_connections_screen.dart';
import '../features/gameplay/presentation/daily_five_screen.dart';
import '../features/gameplay/presentation/find_the_evidence_screen.dart';
import '../features/gameplay/presentation/play_screen.dart';
import '../features/gameplay/presentation/results_screen.dart';
import '../features/gameplay/presentation/verse_scramble_screen.dart';
import '../features/gameplay/presentation/who_am_i_screen.dart';
import '../features/home/clue_screen.dart';
import '../features/home/family_screen.dart';
import '../features/home/welcome_screen.dart';
import '../features/together/together_screen.dart';
import '../features/progress/progress_screen.dart';
import '../features/settings/settings_screen.dart';

Widget _guard(Widget child) => SafeBack(child: child);

Widget _saved(Widget child, Future<void> Function(WidgetRef ref) pause) => SafeBack(pause: pause, child: child);

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => const WelcomeScreen()),
      GoRoute(path: '/play', builder: (context, state) => _saved(const PlayScreen(), (ref) => ref.read(playControllerProvider.notifier).pause())),
      GoRoute(path: '/results', builder: (context, state) => _guard(const ResultsScreen())),
      GoRoute(path: '/who', builder: (context, state) => _saved(const WhoAmIScreen(), (ref) => ref.read(whoAmIControllerProvider.notifier).pause())),
      GoRoute(path: '/who/results', builder: (context, state) => _guard(const WhoAmIResultsScreen())),
      GoRoute(path: '/scramble', builder: (context, state) => _saved(const VerseScrambleScreen(), (ref) => ref.read(verseScrambleControllerProvider.notifier).pause())),
      GoRoute(path: '/scramble/results', builder: (context, state) => _guard(const VerseScrambleResultsScreen())),
      GoRoute(path: '/evidence', builder: (context, state) => _saved(const FindTheEvidenceScreen(), (ref) => ref.read(findTheEvidenceControllerProvider.notifier).pause())),
      GoRoute(path: '/evidence/results', builder: (context, state) => _guard(const FindTheEvidenceResultsScreen())),
      GoRoute(path: '/daily', builder: (context, state) => _guard(const DailyFiveScreen())),
      GoRoute(path: '/daily-connections', builder: (context, state) => _guard(const DailyConnectionsScreen())),
      GoRoute(path: '/map-explorer', builder: (context, state) => _guard(const MapExplorerScreen())),
      GoRoute(path: '/heads-up', builder: (context, state) => _guard(const HeadsUpScreen())),
      GoRoute(path: '/memory', builder: (context, state) => _guard(const MemoryLadderScreen())),
      GoRoute(path: '/daily-reference', builder: (context, state) => _guard(const DailyReferenceScreen())),
      GoRoute(path: '/section-guess', builder: (context, state) => _guard(const SectionGuessScreen())),
      GoRoute(path: '/pair-match', builder: (context, state) => _guard(const PairMatchScreen())),
      GoRoute(path: '/connections', builder: (context, state) => _saved(const ConnectionsScreen(), (ref) => ref.read(connectionsControllerProvider.notifier).pause())),
      GoRoute(path: '/chapter', builder: (context, state) => _saved(const ChapterScreen(), (ref) => ref.read(chapterControllerProvider.notifier).pause())),
      GoRoute(path: '/who-said-it', builder: (context, state) => _saved(const WhoSaidItScreen(), (ref) => ref.read(whoSaidControllerProvider.notifier).pause())),
      GoRoute(path: '/name-that-book', builder: (context, state) => _saved(const NameThatBookScreen(), (ref) => ref.read(nameThatBookControllerProvider.notifier).pause())),
      GoRoute(path: '/round', builder: (context, state) => _saved(const LocalRoundScreen(), (ref) => ref.read(localRoundControllerProvider.notifier).pause())),
      GoRoute(path: '/progress', builder: (context, state) => const ProgressScreen()),
      GoRoute(path: '/settings', builder: (context, state) => const SettingsScreen()),
      GoRoute(path: '/clues', builder: (context, state) => _guard(const ClueScreen())),
      GoRoute(path: '/family', builder: (context, state) => _guard(const FamilyScreen())),
      GoRoute(
        path: '/together',
        builder: (context, state) => _guard(TogetherScreen(mode: state.uri.queryParameters['mode'] ?? 'challenge-a-friend')),
      ),
    ],
  );
});
