import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../application/daily_five_session.dart';
import '../../../design_system/bible_theme.dart';
import '../../scripture/evidence_sheet.dart';
import '../../scripture/teaching_line.dart';
import 'practice_results.dart';
import '../application/who_am_i_session.dart';
import '../domain/finish_the_verse.dart';
import '../domain/who_am_i.dart';

class WhoAmIScreen extends ConsumerStatefulWidget {
  const WhoAmIScreen({super.key});

  @override
  ConsumerState<WhoAmIScreen> createState() => _WhoAmIScreenState();
}

class _WhoAmIScreenState extends ConsumerState<WhoAmIScreen> {
  final _guess = TextEditingController();
  String? _boundId;

  @override
  void dispose() {
    _guess.dispose();
    super.dispose();
  }

  void _bind(WhoAmIState state) {
    final question = state.current;
    if (question == null) return;
    final token = '${question.id}:${state.guessesLeft}:${state.pending == null}';
    if (_boundId == token) return;
    _boundId = token;
    _guess.text = state.draft;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(whoAmIControllerProvider);
    final pack = ref.watch(whoPackProvider);
    final question = state.current;
    _bind(state);
    if (state.phase == WhoPhase.complete) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/who/results');
      });
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Who Am I?'),
        actions: [
          TextButton(
            key: const Key('who-pause'),
            onPressed: () => leaveToDailyOrHome(
              ref,
              context,
              () => ref.read(whoAmIControllerProvider.notifier).pause(),
            ),
            child: const Text('Pause'),
          ),
        ],
      ),
      bottomNavigationBar: question == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: state.pending == null
                    ? FilledButton(
                        key: const Key('submit-guess'),
                        onPressed: () => ref.read(whoAmIControllerProvider.notifier).submit(),
                        child: const Text('Submit name'),
                      )
                    : DailyContinueButton(
                        correct: state.pending!.correct,
                        xpGranted: state.pending!.xpGranted,
                        fallback: FilledButton(
                          key: const Key('who-continue'),
                          onPressed: () => ref.read(whoAmIControllerProvider.notifier).continueRound(),
                          child: Text(state.index + 1 >= state.questions.length ? 'See results' : 'Next person'),
                        ),
                      ),
              ),
            ),
      body: question == null
          ? const Center(child: Text('Choose Who Am I? to start a round.'))
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Text(
                  '${state.index + 1} of ${state.questions.length}',
                  style: const TextStyle(color: BibleColors.muted, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  '${state.guessesLeft} ${state.guessesLeft == 1 ? 'guess' : 'guesses'} left',
                  key: const Key('guesses-left'),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Portraits are off. No licensed likeness is shipped. The clues are the puzzle, and the verses stay hidden until you settle the name.',
                  style: TextStyle(fontSize: 14, height: 1.4, color: BibleColors.muted),
                ),
                const SizedBox(height: 16),
                for (var index = 0; index < state.cluesRevealed; index++)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Clue ${index + 1}',
                            style: const TextStyle(fontWeight: FontWeight.w700, color: BibleColors.primary),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            question.clues[index].text,
                            key: Key('clue-$index'),
                            style: const TextStyle(fontSize: 18, height: 1.45),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            question.clues[index].reference,
                            style: const TextStyle(fontSize: 14, color: BibleColors.muted),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (state.pending == null) ...[
                  const SizedBox(height: 8),
                  TextField(
                    key: const Key('guess-field'),
                    controller: _guess,
                    textInputAction: TextInputAction.done,
                    style: const TextStyle(fontSize: 18),
                    decoration: const InputDecoration(
                      labelText: "Person's name",
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) => ref.read(whoAmIControllerProvider.notifier).setDraft(value),
                    onSubmitted: (_) => ref.read(whoAmIControllerProvider.notifier).submit(),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      key: const Key('next-clue'),
                      onPressed: state.cluesRevealed >= question.clues.length
                          ? null
                          : () => ref.read(whoAmIControllerProvider.notifier).nextClue(),
                      child: Text(
                        state.cluesRevealed >= question.clues.length
                            ? 'All clues are open'
                            : 'Next clue (${xpForWhoAmI(correct: true, cluesRevealed: state.cluesRevealed + 1)} XP if correct)',
                      ),
                    ),
                  ),
                ],
                if (state.notice != null)
                  Text(
                    state.notice!,
                    key: const Key('who-notice'),
                    style: const TextStyle(color: BibleColors.error, fontSize: 16),
                  ),
                if (state.pending != null)
                  _WhoReveal(pack: pack, question: question, outcome: state.pending!),
              ],
            ),
    );
  }
}

class _WhoReveal extends StatelessWidget {
  const _WhoReveal({required this.pack, required this.question, required this.outcome});

  final WhoAmIPack pack;
  final WhoQuestion question;
  final WhoOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final title = outcome.correct ? 'Correct' : 'Not quite';
    final color = outcome.correct ? BibleColors.success : BibleColors.error;
    final xpLine = outcome.duplicate
        ? 'Already recorded. No additional XP.'
        : 'Practice XP recorded: ${outcome.xpGranted}.';
    return Card(
      key: const Key('who-reveal'),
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
            Text(question.identity, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(question.disambiguation, style: const TextStyle(fontSize: 16, height: 1.4)),
            TeachingLine(question.teaching),
            const SizedBox(height: 8),
            Text(xpLine),
            const SizedBox(height: 12),
            for (final clue in question.clues) ...[
              Text(clue.reference, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(clue.evidence, style: scriptureStyle),
              TextButton(
                onPressed: () => showEvidenceSheet(
                  context: context,
                  pack: _versePack(pack, clue),
                  question: VerseQuestion(
                    id: clue.verseId,
                    reference: clue.reference,
                    verseId: clue.verseId,
                    text: clue.evidence,
                    kind: PromptKind.selectOne,
                    blanks: const [],
                    withdrawn: false,
                  ),
                ),
                child: Text('Read ${clue.reference}'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

FinishTheVersePack _versePack(WhoAmIPack pack, WhoClue clue) {
  return FinishTheVersePack(
    packId: pack.packId,
    revision: 1,
    gameId: 'g03-who-am-i',
    translationId: 'kjv-pce-source-v1',
    editionLabel: pack.editionLabel,
    rightsStatus: pack.rightsStatus,
    practiceOnly: pack.practiceOnly,
    independentReview: pack.independentReview,
    reviewedBy: 'local-engineering-pack',
    xpCorrect: 0,
    xpHinted: 0,
    xpIncorrect: 0,
    items: const [],
  );
}

class WhoAmIResultsScreen extends ConsumerWidget {
  const WhoAmIResultsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(whoAmIControllerProvider);
    if (state.phase != WhoPhase.complete) {
      return Scaffold(
        body: Center(
          child: FilledButton(onPressed: () => context.go('/'), child: const Text('Home')),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Who Am I? complete')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text(
            '${state.sessionXp} practice XP',
            key: const Key('who-session-xp'),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          const Text(
            'Earlier correct names score more. This XP stays on this device and is not a ranked score.',
            style: TextStyle(fontSize: 16, height: 1.45),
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
                title: Text(round.identity),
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
                final started = await ref.read(whoAmIControllerProvider.notifier).startReview(ids, book: state.book);
                if (started && context.mounted) context.go('/who');
              },
            ),
            const SizedBox(height: 8),
          ],
          PlaySameBookButton(
            onPressed: () async {
              await ref.read(whoAmIControllerProvider.notifier).startNew(book: state.book);
              if (context.mounted) context.go('/who');
            },
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => context.go('/'),
            child: const Text('Home'),
          ),
        ],
      ),
    );
  }
}
