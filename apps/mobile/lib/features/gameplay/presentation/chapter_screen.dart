import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/bible_theme.dart';
import '../application/chapter_session.dart';
import '../domain/chapter_challenge.dart';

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
              Text('${state.sessionXp} practice XP on this device.', style: const TextStyle(fontSize: 16)),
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
            child: const Text('Pause'),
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
          Text(
            '${state.index + 1} of ${chapter.questions.length}',
            style: const TextStyle(fontWeight: FontWeight.w700, color: BibleColors.primary),
          ),
          const SizedBox(height: 4),
          Text(question.prompt, style: const TextStyle(fontSize: 18, height: 1.35, fontWeight: FontWeight.w700)),
          if (state.notice != null) ...[
            const SizedBox(height: 8),
            Text(state.notice!, key: const Key('chapter-notice'), style: const TextStyle(color: BibleColors.error)),
          ],
          if (pending != null) ...[
            const SizedBox(height: 8),
            Text(
              pending.correct ? 'Correct' : 'Not this answer.',
              key: const Key('chapter-result'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: pending.correct ? BibleColors.success : BibleColors.error,
              ),
            ),
            const SizedBox(height: 4),
            Text(question.evidence.reference, key: const Key('chapter-evidence')),
            Text(question.evidence.text, style: scriptureStyle),
          ],
          const SizedBox(height: 8),
          for (var index = 0; index < question.options.length; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: OutlinedButton(
                key: Key('choice-$index'),
                onPressed: pending == null
                    ? () => ref.read(chapterControllerProvider.notifier).select(question.options[index])
                    : null,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  backgroundColor: state.selected == question.options[index] ? BibleColors.primarySoft : null,
                ),
                child: Text(question.options[index]),
              ),
            ),
        ],
      ),
    );
  }
}
