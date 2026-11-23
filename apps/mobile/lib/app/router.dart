import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/about/about_screen.dart';
import '../features/gameplay/presentation/chapter_screen.dart';
import '../features/gameplay/presentation/local_round_screen.dart';
import '../features/gameplay/presentation/who_said_it_screen.dart';
import '../features/gameplay/presentation/connections_screen.dart';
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

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => const WelcomeScreen()),
      GoRoute(path: '/play', builder: (context, state) => const PlayScreen()),
      GoRoute(path: '/results', builder: (context, state) => const ResultsScreen()),
      GoRoute(path: '/who', builder: (context, state) => const WhoAmIScreen()),
      GoRoute(path: '/who/results', builder: (context, state) => const WhoAmIResultsScreen()),
      GoRoute(path: '/scramble', builder: (context, state) => const VerseScrambleScreen()),
      GoRoute(path: '/scramble/results', builder: (context, state) => const VerseScrambleResultsScreen()),
      GoRoute(path: '/evidence', builder: (context, state) => const FindTheEvidenceScreen()),
      GoRoute(path: '/evidence/results', builder: (context, state) => const FindTheEvidenceResultsScreen()),
      GoRoute(path: '/daily', builder: (context, state) => const DailyFiveScreen()),
      GoRoute(path: '/connections', builder: (context, state) => const ConnectionsScreen()),
      GoRoute(path: '/chapter', builder: (context, state) => const ChapterScreen()),
      GoRoute(path: '/who-said-it', builder: (context, state) => const WhoSaidItScreen()),
      GoRoute(path: '/name-that-book', builder: (context, state) => const NameThatBookScreen()),
      GoRoute(path: '/round', builder: (context, state) => const LocalRoundScreen()),
      GoRoute(path: '/progress', builder: (context, state) => const ProgressScreen()),
      GoRoute(path: '/about', builder: (context, state) => const AboutScreen()),
      GoRoute(path: '/clues', builder: (context, state) => const ClueScreen()),
      GoRoute(path: '/family', builder: (context, state) => const FamilyScreen()),
      GoRoute(
        path: '/together',
        builder: (context, state) => TogetherScreen(mode: state.uri.queryParameters['mode'] ?? 'challenge-a-friend'),
      ),
    ],
  );
});
