import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/bible_theme.dart';
import '../application/name_that_book_session.dart';
import '../application/who_said_it_session.dart';
import '../domain/name_that_book.dart';
import '../domain/who_said_it.dart';

class WhoSaidItScreen extends ConsumerWidget {
  const WhoSaidItScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(whoSaidControllerProvider);
    final item = state.current;
    if (state.phase == WhoSaidPhase.complete) {
      return _Done(title: 'Who Said It?', xp: state.sessionXp, homeKey: 'who-said-home');
    }
    if (item == null) {
      return const Scaffold(body: SafeArea(child: Padding(padding: EdgeInsets.all(20), child: Text('Loading…'))));
    }
    final pending = state.pending;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Who Said It?'),
        actions: [
          TextButton(
            key: const Key('who-said-pause'),
            onPressed: () async {
              await ref.read(whoSaidControllerProvider.notifier).pause();
              if (context.mounted) context.go('/');
            },
            child: const Text('Pause'),
          ),
        ],
      ),
      bottomNavigationBar: _Bar(
        pending: pending != null,
        submitKey: 'submit-who-said',
        continueKey: 'who-said-continue',
        submitLabel: 'Check speaker',
        onSubmit: () => ref.read(whoSaidControllerProvider.notifier).submit(),
        onContinue: () => ref.read(whoSaidControllerProvider.notifier).continueRound(),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Text('${state.index + 1} of ${state.items.length}', style: const TextStyle(fontWeight: FontWeight.w700, color: BibleColors.primary)),
          const SizedBox(height: 8),
          Text(item.quotation, key: const Key('who-said-quotation'), style: scriptureStyle),
          const SizedBox(height: 8),
          Text(item.note, style: const TextStyle(fontSize: 14, height: 1.35, color: BibleColors.muted)),
          if (state.notice != null) ...[
            const SizedBox(height: 8),
            Text(state.notice!, key: const Key('who-said-notice'), style: const TextStyle(color: BibleColors.error)),
          ],
          if (pending != null) ...[
            const SizedBox(height: 8),
            Text(
              pending.correct ? 'Correct' : 'Not this speaker.',
              key: const Key('who-said-result'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: pending.correct ? BibleColors.success : BibleColors.error),
            ),
            const SizedBox(height: 4),
            Text(item.speakerNote, key: const Key('who-said-note')),
            const SizedBox(height: 4),
            Text(item.evidence.reference, style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(item.evidence.text, style: scriptureStyle),
          ],
          const SizedBox(height: 12),
          for (var index = 0; index < item.options.length; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: OutlinedButton(
                key: Key('speaker-$index'),
                onPressed: pending == null ? () => ref.read(whoSaidControllerProvider.notifier).select(item.options[index]) : null,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  backgroundColor: state.selected == item.options[index] ? BibleColors.primarySoft : null,
                ),
                child: Text(item.options[index]),
              ),
            ),
        ],
      ),
    );
  }
}

class NameThatBookScreen extends ConsumerWidget {
  const NameThatBookScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(nameThatBookControllerProvider);
    final item = state.current;
    if (state.phase == BookPhase.complete) {
      return _Done(title: 'Name That Book', xp: state.sessionXp, homeKey: 'book-home');
    }
    if (item == null) {
      return const Scaffold(body: SafeArea(child: Padding(padding: EdgeInsets.all(20), child: Text('Loading…'))));
    }
    final pending = state.pending;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Name That Book'),
        actions: [
          TextButton(
            key: const Key('book-pause'),
            onPressed: () async {
              await ref.read(nameThatBookControllerProvider.notifier).pause();
              if (context.mounted) context.go('/');
            },
            child: const Text('Pause'),
          ),
        ],
      ),
      bottomNavigationBar: _Bar(
        pending: pending != null,
        submitKey: 'submit-book',
        continueKey: 'book-continue',
        submitLabel: 'Check book',
        onSubmit: () => ref.read(nameThatBookControllerProvider.notifier).submit(),
        onContinue: () => ref.read(nameThatBookControllerProvider.notifier).continueRound(),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Text('${state.index + 1} of ${state.items.length}', style: const TextStyle(fontWeight: FontWeight.w700, color: BibleColors.primary)),
          const SizedBox(height: 8),
          const Text('Which book are these words in?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(item.quotation, key: const Key('book-quotation'), style: scriptureStyle),
          if (state.notice != null) ...[
            const SizedBox(height: 8),
            Text(state.notice!, key: const Key('book-notice'), style: const TextStyle(color: BibleColors.error)),
          ],
          if (pending != null) ...[
            const SizedBox(height: 8),
            Text(
              pending.correct ? 'Correct' : 'Not this book.',
              key: const Key('book-result'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: pending.correct ? BibleColors.success : BibleColors.error),
            ),
            const SizedBox(height: 4),
            Text(item.evidence.reference, key: const Key('book-reference'), style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(item.evidence.text, style: scriptureStyle),
          ],
          const SizedBox(height: 12),
          for (var index = 0; index < item.options.length; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: OutlinedButton(
                key: Key('book-$index'),
                onPressed: pending == null ? () => ref.read(nameThatBookControllerProvider.notifier).select(item.options[index]) : null,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  backgroundColor: state.selected == item.options[index] ? BibleColors.primarySoft : null,
                ),
                child: Text(item.options[index]),
              ),
            ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.pending,
    required this.submitKey,
    required this.continueKey,
    required this.submitLabel,
    required this.onSubmit,
    required this.onContinue,
  });

  final bool pending;
  final String submitKey;
  final String continueKey;
  final String submitLabel;
  final VoidCallback onSubmit;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: FilledButton(
          key: Key(pending ? continueKey : submitKey),
          onPressed: pending ? onContinue : onSubmit,
          child: Text(pending ? 'Next quotation' : submitLabel),
        ),
      ),
    );
  }
}

class _Done extends StatelessWidget {
  const _Done({required this.title, required this.xp, required this.homeKey});

  final String title;
  final int xp;
  final String homeKey;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('$xp practice XP on this device.', style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 16),
            FilledButton(key: Key(homeKey), onPressed: () => context.go('/'), child: const Text('Back home')),
          ],
        ),
      ),
    );
  }
}
