import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../application/daily_five_session.dart';
import '../../../design_system/bible_theme.dart';
import '../../progress/progress_store.dart';
import '../../scripture/evidence_sheet.dart';
import '../../scripture/marked_verse.dart';
import '../../scripture/teaching_line.dart';
import '../domain/round_rhythm.dart';
import '../application/play_session.dart';
import '../domain/finish_the_verse.dart';

class PlayScreen extends ConsumerStatefulWidget {
  const PlayScreen({super.key});

  @override
  ConsumerState<PlayScreen> createState() => _PlayScreenState();
}

class _PlayScreenState extends ConsumerState<PlayScreen> {
  final _typed = TextEditingController();
  String? _boundQuestionId;

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  void _bindTyped(PlayViewState state) {
    final question = state.current;
    if (question == null || question.kind != PromptKind.typedRecall) return;
    if (_boundQuestionId == question.id) return;
    _boundQuestionId = question.id;
    _typed.text = state.responses[0] ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(playControllerProvider);
    final pack = ref.watch(packProvider);
    final question = state.current;
    _bindTyped(state);
    if (state.phase == PlayPhase.complete) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/results');
      });
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Finish the Verse'),
        actions: [
          TextButton(
            key: const Key('pause'),
            onPressed: () => leaveToDailyOrHome(
              ref,
              context,
              () => ref.read(playControllerProvider.notifier).pause(),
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
                        key: const Key('submit-answer'),
                        onPressed: () => ref.read(playControllerProvider.notifier).submit(),
                        child: const Text('Check'),
                      )
                    : DailyContinueButton(
                        correct: state.pending!.correct,
                        xpGranted: state.pending!.xpGranted,
                        fallback: FilledButton(
                          key: const Key('continue'),
                          onPressed: () => ref.read(playControllerProvider.notifier).continueRound(),
                          child: Text(
                            state.index + 1 >= state.questions.length ? 'See results' : 'Continue',
                          ),
                        ),
                      ),
              ),
            ),
      body: question == null
          ? const Center(child: Text('Choose Play now to start a round.'))
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Text(
                  '${state.index + 1} of ${state.questions.length}',
                  key: const Key('question-progress'),
                  style: const TextStyle(color: BibleColors.muted, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                const Text('Untimed practice', style: TextStyle(color: BibleColors.muted)),
                const SizedBox(height: 12),
                Text(
                  question.reference,
                  key: const Key('reference'),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  _prompt(question.kind),
                  style: const TextStyle(fontSize: 16, height: 1.4),
                ),
                const SizedBox(height: 8),
                Text(
                  state.exactMemory ? exactMemoryRules : practiceRules,
                  key: const Key('mode-rules'),
                  style: const TextStyle(fontSize: 14, height: 1.4, color: BibleColors.muted),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: _VerseText(question: question, responses: state.responses),
                  ),
                ),
                const SizedBox(height: 16),
                if (question.kind == PromptKind.typedRecall)
                  TextField(
                    key: const Key('typed-answer'),
                    controller: _typed,
                    enabled: state.pending == null,
                    minLines: 1,
                    maxLines: 3,
                    textInputAction: TextInputAction.done,
                    style: const TextStyle(fontSize: 18),
                    decoration: const InputDecoration(
                      labelText: 'Missing words',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) => ref.read(playControllerProvider.notifier).setTyped(value),
                    onSubmitted: (_) => ref.read(playControllerProvider.notifier).submit(),
                  )
                else
                  for (final blank in question.blanks) ...[
                    if (question.blanks.length > 1)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text('Blank ${blank.index + 1}', style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    _ChoiceRow(
                      question: question,
                      blank: blank,
                      seed: state.seed,
                      hintUsed: state.hintUsed,
                      selected: state.responses[blank.index],
                      revealed: state.pending != null,
                      locked: state.hintUsed && blank.index == question.blanks.first.index && question.kind == PromptKind.selectMultiple,
                      onSelected: (option) => ref.read(playControllerProvider.notifier).selectOption(blank.index, option),
                    ),
                    const SizedBox(height: 12),
                  ],
                if (state.pending == null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      key: const Key('hint'),
                      onPressed: state.hintUsed ? null : () => ref.read(playControllerProvider.notifier).useHint(),
                      child: Text(state.hintUsed ? 'Hint used' : 'Hint'),
                    ),
                  ),
                if (state.hintUsed && state.pending == null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      question.kind == PromptKind.typedRecall
                          ? typedHint(question.blanks.single.answer)
                          : question.kind == PromptKind.selectMultiple
                          ? 'Hint: the first blank is filled in. A correct answer now scores 60 XP.'
                          : 'Hint: two choices remain. A correct answer now scores 60 XP.',
                      style: const TextStyle(fontSize: 14, height: 1.4, color: BibleColors.muted),
                    ),
                  ),
                if (state.validationMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      state.validationMessage!,
                      key: const Key('validation-message'),
                      style: const TextStyle(color: BibleColors.error, fontSize: 16),
                    ),
                  ),
                if (state.pending != null) _Reveal(pack: pack, question: question, outcome: state.pending!),
                TextButton(
                  key: const Key('report'),
                  onPressed: () => _reportUnavailable(context),
                  child: const Text('Report a problem'),
                ),
              ],
            ),
    );
  }
}

String _prompt(PromptKind kind) {
  return switch (kind) {
    PromptKind.selectOne => 'Choose the missing word.',
    PromptKind.selectMultiple => 'Choose a word for each blank.',
    PromptKind.typedRecall => 'Type the missing words.',
  };
}

class _VerseText extends StatelessWidget {
  const _VerseText({required this.question, required this.responses});

  final VerseQuestion question;
  final Map<int, String> responses;

  @override
  Widget build(BuildContext context) {
    final spans = presentVerse(text: question.text, blanks: question.blanks, filled: responses);
    return Text.rich(
      TextSpan(
        children: [
          for (final span in spans)
            TextSpan(
              text: span.text,
              style: scriptureStyle.copyWith(
                fontWeight: span.isBlank ? FontWeight.w700 : FontWeight.w400,
                color: span.isBlank ? BibleColors.primary : BibleColors.ink,
                decoration: span.isBlank ? TextDecoration.underline : null,
              ),
            ),
        ],
      ),
    );
  }
}

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    required this.question,
    required this.blank,
    required this.seed,
    required this.hintUsed,
    required this.selected,
    required this.revealed,
    required this.locked,
    required this.onSelected,
  });

  final VerseQuestion question;
  final Blank blank;
  final int seed;
  final bool hintUsed;
  final String? selected;
  final bool revealed;
  final bool locked;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final ordered = orderedOptions(
      options: blank.options,
      seed: seed,
      questionId: question.id,
      blankIndex: blank.index,
    );
    final visible = visibleOptions(blank: blank, ordered: ordered, hintUsed: hintUsed);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in visible)
          _ChoiceTile(
            option: option,
            selected: selected == option,
            revealed: revealed,
            correctOption: option == blank.answer,
            enabled: !revealed && !locked,
            onTap: () => onSelected(option),
            choiceKey: Key('option-${blank.index}-$option'),
          ),
      ],
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.option,
    required this.selected,
    required this.revealed,
    required this.correctOption,
    required this.enabled,
    required this.onTap,
    required this.choiceKey,
  });

  final String option;
  final bool selected;
  final bool revealed;
  final bool correctOption;
  final bool enabled;
  final VoidCallback onTap;
  final Key choiceKey;

  @override
  Widget build(BuildContext context) {
    var background = BibleColors.surface;
    var foreground = BibleColors.ink;
    var border = BibleColors.border;
    if (!revealed && selected) {
      background = BibleColors.primarySoft;
      border = BibleColors.primary;
    } else if (revealed && correctOption) {
      background = const Color(0xFFE5F4EC);
      foreground = BibleColors.success;
      border = BibleColors.success;
    } else if (revealed && selected && !correctOption) {
      background = const Color(0xFFF8E8EA);
      foreground = BibleColors.error;
      border = BibleColors.error;
    }
    return Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: border),
      ),
      child: InkWell(
        key: choiceKey,
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(option, style: TextStyle(fontSize: 16, color: foreground, fontWeight: FontWeight.w600)),
          ),
        ),
      ),
    );
  }
}

class _Reveal extends StatelessWidget {
  const _Reveal({required this.pack, required this.question, required this.outcome});

  final FinishTheVersePack pack;
  final VerseQuestion question;
  final AttemptOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final title = outcome.correct ? 'Correct' : 'Not quite';
    final color = outcome.correct ? BibleColors.success : BibleColors.error;
    final xpLine = outcome.duplicate
        ? 'Already recorded. No additional XP.'
        : 'Practice XP recorded: ${outcome.xpGranted}.';
    return Card(
      key: const Key('verse-reveal'),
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
            if (outcome.correct)
              MarkedVerse(
                key: const Key('verse-focus'),
                text: question.text,
                mark: supportingSpan(text: question.text, answer: question.blanks.map((blank) => blank.answer).join(' ')),
              )
            else
              Text(question.text, key: const Key('verse-focus'), style: scriptureStyle),
            TeachingLine(question.teaching),
            const SizedBox(height: 8),
            Text(xpLine, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 8),
            TextButton(
              key: const Key('evidence'),
              onPressed: () => showEvidenceSheet(context: context, pack: pack, question: question),
              child: Text('Read ${question.reference}'),
            ),
          ],
        ),
      ),
    );
  }
}

void _reportUnavailable(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Reports are off'),
        content: const Text(
          'Nothing is sent. This build has no review queue, so a report cannot be filed yet.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close')),
        ],
      );
    },
  );
}
