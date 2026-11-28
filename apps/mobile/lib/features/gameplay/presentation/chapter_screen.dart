import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/bible_theme.dart';
import '../../../design_system/celebration.dart';
import '../../../design_system/choice_tile.dart';
import '../../../design_system/result_card.dart';
import '../../../design_system/round_progress.dart';
import '../application/chapter_session.dart';
import '../domain/chapter_challenge.dart';
import '../domain/option_order.dart';

class ChapterScreen extends ConsumerWidget {
  const ChapterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(chapterControllerProvider);
    final chapter = state.chapter;
    final question = state.current;
    if (state.phase == ChapterPhase.complete && chapter != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Who Knows the Chapter?')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(chapter.reference, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              SessionCelebration(xp: state.sessionXp),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('chapter-home'),
                onPressed: () => context.go('/'),
                child: const Text('Back home'),
              ),
            ],
          ),
        ),
      );
    }
    if (chapter == null || question == null) {
      return const Scaffold(body: SafeArea(child: Padding(padding: EdgeInsets.all(20), child: Text('Loading…'))));
    }
    final pending = state.pending;
    final options = shuffledOptions(question.options, state.seed + state.index);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Who Knows the Chapter?'),
        actions: [
          TextButton(
            key: const Key('chapter-pause'),
            onPressed: () async {
              await ref.read(chapterControllerProvider.notifier).pause();
              if (context.mounted) context.go('/');
            },
            child: const Text('Save and leave'),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: pending == null
              ? FilledButton(
                  key: const Key('submit-chapter'),
                  onPressed: () => ref.read(chapterControllerProvider.notifier).submit(),
                  child: const Text('Check answer'),
                )
              : FilledButton(
                  key: const Key('chapter-continue'),
                  onPressed: () => ref.read(chapterControllerProvider.notifier).continueRound(),
                  child: const Text('Next question'),
                ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Text(chapter.reference, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text(
            'Open book. The chapter stays on this screen. Another Bible nearby is not blocked.',
            key: Key('chapter-open-book'),
            style: TextStyle(fontSize: 14, height: 1.35, color: BibleColors.muted),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final verse in chapter.verses)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text('${verse.verse}. ${verse.text}', key: Key('chapter-verse-${verse.verse}')),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          RoundProgress(index: state.index, total: chapter.questions.length),
          const SizedBox(height: 4),
          Text(question.prompt, style: const TextStyle(fontSize: 18, height: 1.35, fontWeight: FontWeight.w700)),
          if (state.notice != null) ...[
            const SizedBox(height: 8),
            Text(state.notice!, key: const Key('chapter-notice'), style: const TextStyle(color: BibleColors.error)),
          ],
          const SizedBox(height: 8),
          for (var index = 0; index < options.length; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ChoiceTile(
                key: Key('choice-$index'),
                label: options[index],
                status: choiceStatus(option: options[index], selected: state.selected, answer: question.answer, revealed: pending != null),
                onTap: pending == null ? () => ref.read(chapterControllerProvider.notifier).select(options[index]) : null,
              ),
            ),
          if (pending != null)
            ResultCard(
              key: ValueKey('result-${question.id}'),
              correct: pending.correct,
              title: pending.correct ? 'Correct' : 'Not this answer.',
              titleKey: const Key('chapter-result'),
              xpGranted: pending.xpGranted,
              duplicate: pending.duplicate,
              children: [
                Text(question.evidence.reference, key: const Key('chapter-evidence')),
                Text(question.evidence.text, style: scriptureStyle),
              ],
            ),
        ],
      ),
    );
  }
}
