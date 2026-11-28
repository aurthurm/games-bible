import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../design_system/celebration.dart';
import '../../scripture/evidence_sheet.dart';
import '../application/play_session.dart';
import 'practice_results.dart';

class ResultsScreen extends ConsumerWidget {
  const ResultsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(playControllerProvider);
    final pack = ref.watch(packProvider);
    if (state.phase != PlayPhase.complete) {
      return Scaffold(
        body: Center(
          child: FilledButton(onPressed: () => context.go('/'), child: const Text('Home')),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Round complete')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          SessionCelebration(
            xp: state.sessionXp,
            xpKey: const Key('session-xp'),
            correct: state.rounds.where((round) => round.correct).length,
            total: state.rounds.length,
          ),
          const SizedBox(height: 8),
          const Text(
            'This XP stays on this device. It is practice progress, not a ranked score, and paying cannot change it.',
            style: TextStyle(fontSize: 16, height: 1.45),
          ),
          const SizedBox(height: 16),
          ...learningSummary(
            rounds: [
              for (final round in state.rounds)
                RoundScore(
                  questionId: round.questionId,
                  verse: round.reference,
                  correct: round.correct,
                  hintUsed: round.hintUsed,
                ),
            ],
            book: state.book,
          ),
          for (final round in state.rounds)
            Card(
              child: ListTile(
                title: Text(round.reference),
                subtitle: Text(
                  round.correct
                      ? (round.duplicate ? 'Correct · already recorded' : 'Correct · ${round.xpGranted} XP')
                      : 'Not quite · 0 XP',
                ),
                trailing: const Icon(Icons.menu_book),
                onTap: () {
                  final question = pack.tryById(round.questionId);
                  if (question == null) return;
                  showEvidenceSheet(context: context, pack: pack, question: question);
                },
              ),
            ),
          const SizedBox(height: 16),
          if (state.rounds.any((round) => !round.cleanRecall)) ...[
            ReviewTheseButton(
              onPressed: () async {
                final ids = [
                  for (final round in state.rounds)
                    if (!round.cleanRecall) round.questionId,
                ];
                final started = await ref.read(playControllerProvider.notifier).startReview(ids, book: state.book);
                if (started && context.mounted) context.go('/play');
              },
            ),
            const SizedBox(height: 8),
          ],
          PlaySameBookButton(
            onPressed: () async {
              await ref.read(playControllerProvider.notifier).startNew(exactMemory: state.exactMemory, book: state.book);
              if (context.mounted) context.go('/play');
            },
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            key: const Key('home'),
            onPressed: () => context.go('/'),
            child: const Text('Home'),
          ),
        ],
      ),
    );
  }
}
