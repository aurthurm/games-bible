import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/bible_theme.dart';
import '../application/daily_five_session.dart';
import '../application/verse_scramble_session.dart';
import '../../scripture/teaching_line.dart';
import '../domain/verse_scramble.dart';
import 'practice_results.dart';

class VerseScrambleScreen extends ConsumerWidget {
  const VerseScrambleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(verseScrambleControllerProvider);
    final verse = state.current;
    if (state.phase == ScramblePhase.complete) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go('/scramble/results');
      });
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verse Scramble'),
        actions: [
          TextButton(
            key: const Key('scramble-pause'),
            onPressed: () => leaveToDailyOrHome(
              ref,
              context,
              () => ref.read(verseScrambleControllerProvider.notifier).pause(),
            ),
            child: const Text('Pause'),
          ),
        ],
      ),
      bottomNavigationBar: verse == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: state.pending == null
                    ? FilledButton(
                        key: const Key('submit-scramble'),
                        onPressed: () => ref.read(verseScrambleControllerProvider.notifier).submit(),
                        child: const Text('Check order'),
                      )
                    : DailyContinueButton(
                        correct: state.pending!.correct,
                        xpGranted: state.pending!.xpGranted,
                        fallback: FilledButton(
                          key: const Key('scramble-continue'),
                          onPressed: () => ref.read(verseScrambleControllerProvider.notifier).continueRound(),
                          child: Text(state.index + 1 >= state.verses.length ? 'See results' : 'Next verse'),
                        ),
                      ),
              ),
            ),
      body: verse == null
          ? const Center(child: Text('Choose Verse Scramble to start a round.'))
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Text(
                  '${state.index + 1} of ${state.verses.length}',
                  style: const TextStyle(color: BibleColors.muted, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(verse.reference, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  verse.tileKind == 'phrase'
                      ? 'Tap a phrase to add it. Tap a placed phrase to send it back. Dragging onto the line does the same thing.'
                      : 'Tap a word to add it. Tap a placed word to send it back. Capital letters and punctuation stay on the tile.',
                  style: const TextStyle(fontSize: 16, height: 1.45),
                ),
                const SizedBox(height: 16),
                Text('Your order', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                DragTarget<String>(
                  onAcceptWithDetails: (details) {
                    ref.read(verseScrambleControllerProvider.notifier).moveToAnswer(details.data);
                  },
                  builder: (context, candidate, rejected) {
                    return _TileWrap(
                      ids: state.answerIds,
                      verse: verse,
                      enabled: state.pending == null,
                      onTap: (id) => ref.read(verseScrambleControllerProvider.notifier).moveToBank(id),
                      emptyLabel: 'The line is empty.',
                    );
                  },
                ),
                const SizedBox(height: 16),
                Text('Tiles', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                _TileWrap(
                  ids: state.bankIds,
                  verse: verse,
                  enabled: state.pending == null,
                  onTap: (id) => ref.read(verseScrambleControllerProvider.notifier).moveToAnswer(id),
                  emptyLabel: 'Every tile is on the line.',
                ),
                if (state.pending == null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      key: const Key('scramble-hint'),
                      onPressed: state.hintUsed
                          ? null
                          : () => ref.read(verseScrambleControllerProvider.notifier).useHint(),
                      child: Text(state.hintUsed ? 'Hint used' : 'Hint: place the next tile'),
                    ),
                  ),
                if (state.notice != null)
                  Text(
                    state.notice!,
                    key: const Key('scramble-notice'),
                    style: const TextStyle(color: BibleColors.error, fontSize: 16),
                  ),
                if (state.pending != null) _ScrambleReveal(verse: verse, outcome: state.pending!),
              ],
            ),
    );
  }
}

class _TileWrap extends StatelessWidget {
  const _TileWrap({
    required this.ids,
    required this.verse,
    required this.enabled,
    required this.onTap,
    required this.emptyLabel,
  });

  final List<String> ids;
  final ScrambleVerse verse;
  final bool enabled;
  final ValueChanged<String> onTap;
  final String emptyLabel;

  @override
  Widget build(BuildContext context) {
    if (ids.isEmpty) {
      return Container(
        constraints: const BoxConstraints(minHeight: 48),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: BibleColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: BibleColors.border),
        ),
        child: Text(emptyLabel, style: const TextStyle(color: BibleColors.muted)),
      );
    }
    final byId = {for (final token in verse.tokens) token.id: token};
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final id in ids)
          _Tile(
            id: id,
            label: byId[id]?.text ?? id,
            enabled: enabled,
            onTap: () => onTap(id),
          ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.id, required this.label, required this.enabled, required this.onTap});

  final String id;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Widget chip({Key? key}) {
      return Material(
        color: BibleColors.primarySoft,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: BibleColors.primary),
        ),
        child: InkWell(
          key: key,
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ),
        ),
      );
    }

    if (!enabled) return chip(key: Key('tile-$id'));
    return Draggable<String>(
      data: id,
      feedback: chip(),
      childWhenDragging: Opacity(opacity: 0.4, child: chip()),
      child: chip(key: Key('tile-$id')),
    );
  }
}

class _ScrambleReveal extends StatelessWidget {
  const _ScrambleReveal({required this.verse, required this.outcome});

  final ScrambleVerse verse;
  final ScrambleOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final title = outcome.correct ? 'Correct' : 'Not quite';
    final color = outcome.correct ? BibleColors.success : BibleColors.error;
    final xpLine = outcome.duplicate
        ? 'Already recorded. No additional XP.'
        : 'Practice XP recorded: ${outcome.xpGranted}.';
    return Card(
      key: const Key('scramble-reveal'),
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
            Text(xpLine, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 12),
            Text(verse.text, key: const Key('scramble-verse'), style: scriptureStyle),
            TeachingLine(verse.teaching),
            const SizedBox(height: 8),
            Text(verse.verseId, style: const TextStyle(fontSize: 14, color: BibleColors.muted)),
          ],
        ),
      ),
    );
  }
}

class VerseScrambleResultsScreen extends ConsumerWidget {
  const VerseScrambleResultsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(verseScrambleControllerProvider);
    if (state.phase != ScramblePhase.complete) {
      return Scaffold(
        body: Center(
          child: FilledButton(onPressed: () => context.go('/'), child: const Text('Home')),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Verse Scramble complete')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text(
            '${state.sessionXp} practice XP',
            key: const Key('scramble-session-xp'),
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
                    .read(verseScrambleControllerProvider.notifier)
                    .startReview(ids, book: state.book);
                if (started && context.mounted) context.go('/scramble');
              },
            ),
            const SizedBox(height: 8),
          ],
          PlaySameBookButton(
            onPressed: () async {
              await ref.read(verseScrambleControllerProvider.notifier).startNew(book: state.book);
              if (context.mounted) context.go('/scramble');
            },
          ),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: () => context.go('/'), child: const Text('Home')),
        ],
      ),
    );
  }
}
