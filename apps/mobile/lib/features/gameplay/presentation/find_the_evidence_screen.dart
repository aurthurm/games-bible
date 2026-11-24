import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/bible_theme.dart';
import '../application/daily_five_session.dart';
import '../application/find_the_evidence_session.dart';
import '../../scripture/teaching_line.dart';
import '../domain/find_the_evidence.dart';
import 'practice_results.dart';

class FindTheEvidenceScreen extends ConsumerWidget {
  const FindTheEvidenceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(findTheEvidenceControllerProvider);
    final item = state.current;
    if (state.phase == EvidencePhase.complete) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go('/evidence/results');
      });
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Find the Evidence'),
        actions: [
          TextButton(
            key: const Key('evidence-pause'),
            onPressed: () => leaveToDailyOrHome(
              ref,
              context,
              () => ref.read(findTheEvidenceControllerProvider.notifier).pause(),
            ),
            child: const Text('Pause'),
          ),
        ],
      ),
      bottomNavigationBar: item == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: state.pending == null
                    ? FilledButton(
                        key: const Key('submit-evidence'),
                        onPressed: () => ref.read(findTheEvidenceControllerProvider.notifier).submit(),
                        child: const Text('Check passage'),
                      )
                    : DailyContinueButton(
                        correct: state.pending!.correct,
                        xpGranted: state.pending!.xpGranted,
                        fallback: FilledButton(
                          key: const Key('evidence-continue'),
                          onPressed: () => ref.read(findTheEvidenceControllerProvider.notifier).continueRound(),
                          child: Text(state.index + 1 >= state.items.length ? 'See results' : 'Next claim'),
                        ),
                      ),
              ),
            ),
      body: item == null
          ? const Center(child: Text('Choose Find the Evidence to start a round.'))
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Text(
                  '${state.index + 1} of ${state.items.length}',
                  style: const TextStyle(color: BibleColors.muted, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(item.claim, key: const Key('evidence-claim'), style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                const Text(
                  'Choose the passage that supports the claim. Writing an explanation is off in this round. The supporting words are marked only after you check.',
                  style: TextStyle(fontSize: 16, height: 1.45),
                ),
                const SizedBox(height: 16),
                if (state.pending != null) _EvidenceReveal(item: item, outcome: state.pending!),
                for (final passage in orderedPassages(item, state.seed))
                  _PassageCard(
                    passage: passage,
                    selected: state.selectedPassageId == passage.passageId,
                    revealed: state.pending != null,
                    correctPassage: passage.passageId == item.correctPassageId,
                    onTap: state.pending == null
                        ? () => ref.read(findTheEvidenceControllerProvider.notifier).select(passage.passageId)
                        : null,
                  ),
                if (state.notice != null)
                  Text(
                    state.notice!,
                    key: const Key('evidence-notice'),
                    style: const TextStyle(color: BibleColors.error, fontSize: 16),
                  ),
              ],
            ),
    );
  }
}

class _PassageCard extends StatelessWidget {
  const _PassageCard({
    required this.passage,
    required this.selected,
    required this.revealed,
    required this.correctPassage,
    required this.onTap,
  });

  final EvidencePassage passage;
  final bool selected;
  final bool revealed;
  final bool correctPassage;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    var border = BibleColors.border;
    var background = BibleColors.surface;
    if (!revealed && selected) {
      border = BibleColors.primary;
      background = BibleColors.primarySoft;
    } else if (revealed && correctPassage) {
      border = BibleColors.success;
      background = const Color(0xFFE5F4EC);
    } else if (revealed && selected && !correctPassage) {
      border = BibleColors.error;
      background = const Color(0xFFF8E8EA);
    }
    final showFull = (revealed && correctPassage) || selected;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: border, width: selected || revealed ? 2 : 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              key: Key('passage-${passage.passageId}'),
              onTap: onTap,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          passage.reference,
                          style: const TextStyle(fontWeight: FontWeight.w700, color: BibleColors.primary),
                        ),
                      ),
                      if (!revealed)
                        Text(
                          selected ? 'Chosen' : 'Choose',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: _PassageText(
                passage: passage,
                highlight: revealed && correctPassage,
                expanded: showFull,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PassageText extends StatelessWidget {
  const _PassageText({required this.passage, required this.highlight, required this.expanded});

  final EvidencePassage passage;
  final bool highlight;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final start = passage.spanStart;
    final end = passage.spanEnd;
    if (!highlight || start == null || end == null) {
      return Text(
        passage.text,
        style: scriptureStyle,
        maxLines: expanded ? null : 3,
        overflow: expanded ? TextOverflow.visible : TextOverflow.ellipsis,
      );
    }
    return Text.rich(
      TextSpan(
        style: scriptureStyle,
        children: [
          TextSpan(text: passage.text.substring(0, start)),
          TextSpan(
            text: passage.text.substring(start, end),
            style: scriptureStyle.copyWith(fontWeight: FontWeight.w700, backgroundColor: const Color(0xFFFFE8A3)),
          ),
          TextSpan(text: passage.text.substring(end)),
        ],
      ),
    );
  }
}

class _EvidenceReveal extends StatelessWidget {
  const _EvidenceReveal({required this.item, required this.outcome});

  final EvidenceItem item;
  final EvidenceOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final title = outcome.correct ? 'Correct' : 'Not quite';
    final color = outcome.correct ? BibleColors.success : BibleColors.error;
    final xpLine = outcome.duplicate
        ? 'Already recorded. No additional XP.'
        : 'Practice XP recorded: ${outcome.xpGranted}.';
    final span = item.correct.span ?? '';
    return Card(
      key: const Key('evidence-reveal'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(outcome.correct ? Icons.check_circle : Icons.cancel, color: color),
                const SizedBox(width: 8),
                Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: color)),
              ],
            ),
            const SizedBox(height: 8),
            Text(item.correct.reference, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text('Supporting words: $span', key: const Key('evidence-span')),
            TeachingLine(item.teaching),
            const SizedBox(height: 8),
            Text(xpLine),
            const SizedBox(height: 8),
            Text(item.correct.verseId, style: const TextStyle(fontSize: 14, color: BibleColors.muted)),
          ],
        ),
      ),
    );
  }
}

class FindTheEvidenceResultsScreen extends ConsumerWidget {
  const FindTheEvidenceResultsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(findTheEvidenceControllerProvider);
    if (state.phase != EvidencePhase.complete) {
      return Scaffold(
        body: Center(
          child: FilledButton(onPressed: () => context.go('/'), child: const Text('Home')),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Find the Evidence complete')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text(
            '${state.sessionXp} practice XP',
            key: const Key('evidence-session-xp'),
            style: Theme.of(context).textTheme.headlineMedium,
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
                  verse: round.verse,
                  correct: round.correct,
                  hintUsed: round.hintUsed,
                ),
            ],
            book: state.book,
          ),
          for (final round in state.rounds)
            Card(
              child: ListTile(
                title: Text(round.claim),
                subtitle: Text(
                  round.correct
                      ? (round.duplicate ? 'Correct · already recorded' : 'Correct · ${round.xpGranted} XP')
                      : 'Not quite · 0 XP',
                ),
              ),
            ),
          const SizedBox(height: 16),
          if (state.rounds.any((round) => !(round.correct && !round.hintUsed))) ...[
            ReviewTheseButton(
              onPressed: () async {
                final ids = [
                  for (final round in state.rounds)
                    if (!(round.correct && !round.hintUsed)) round.questionId,
                ];
                final started = await ref
                    .read(findTheEvidenceControllerProvider.notifier)
                    .startReview(ids, book: state.book);
                if (started && context.mounted) context.go('/evidence');
              },
            ),
            const SizedBox(height: 8),
          ],
          PlaySameBookButton(
            onPressed: () async {
              await ref.read(findTheEvidenceControllerProvider.notifier).startNew(book: state.book);
              if (context.mounted) context.go('/evidence');
            },
          ),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: () => context.go('/'), child: const Text('Home')),
        ],
      ),
    );
  }
}
