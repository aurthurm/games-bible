import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/bible_theme.dart';
import '../application/connections_session.dart';
import '../domain/connections.dart';

class ConnectionsScreen extends ConsumerWidget {
  const ConnectionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(connectionsControllerProvider);
    final board = state.current;
    if (state.phase == ConnectionsPhase.idle || (state.phase == ConnectionsPhase.playing && board == null)) {
      return const Scaffold(body: SafeArea(child: Padding(padding: EdgeInsets.all(20), child: Text('Loading…'))));
    }
    if (state.phase == ConnectionsPhase.complete) {
      return Scaffold(
        appBar: AppBar(title: const Text('Bible Connections')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Boards finished', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text('${state.sessionXp} practice XP on this device.', style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('connections-home'),
                onPressed: () => context.go('/'),
                child: const Text('Back home'),
              ),
            ],
          ),
        ),
      );
    }
    final pending = state.pending;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bible Connections'),
        actions: [
          TextButton(
            key: const Key('connections-pause'),
            onPressed: () async {
              await ref.read(connectionsControllerProvider.notifier).pause();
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
                  key: const Key('check-groups'),
                  onPressed: () => ref.read(connectionsControllerProvider.notifier).check(),
                  child: const Text('Check groups'),
                )
              : FilledButton(
                  key: const Key('connections-continue'),
                  onPressed: () => ref.read(connectionsControllerProvider.notifier).continueRound(),
                  child: Text(pending.boardComplete ? 'Next board' : 'Keep sorting'),
                ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Text(board!.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text(
            'The group names are shown. Put four words in each one.',
            style: TextStyle(fontSize: 14, height: 1.35, color: BibleColors.muted),
          ),
          if (state.notice != null) ...[
            const SizedBox(height: 8),
            Text(state.notice!, key: const Key('connections-notice'), style: const TextStyle(color: BibleColors.error)),
          ],
          if (pending != null) ...[
            const SizedBox(height: 8),
            Text(
              pending.correctCount > 0 ? 'Correct' : 'Those four do not belong together.',
              key: const Key('connections-result'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: pending.correctCount > 0 ? BibleColors.success : BibleColors.error,
              ),
            ),
          ],
          const SizedBox(height: 12),
          for (final group in board.groups) _GroupCard(group: group, state: state),
          const SizedBox(height: 8),
          const Text('Words', style: TextStyle(fontWeight: FontWeight.w700, color: BibleColors.primary)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final word in state.bank)
                OutlinedButton(
                  key: Key('word-$word'),
                  onPressed: pending == null
                      ? () => ref.read(connectionsControllerProvider.notifier).selectWord(word)
                      : null,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: state.selectedWord == word ? BibleColors.primarySoft : null,
                    minimumSize: const Size(48, 48),
                  ),
                  child: Text(word),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GroupCard extends ConsumerWidget {
  const _GroupCard({required this.group, required this.state});

  final ConnectionGroup group;
  final ConnectionsState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final solved = state.solved.contains(group.id);
    final placed = [for (final entry in state.placement.entries) if (entry.value == group.id) entry.key];
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        key: Key('group-${group.id}'),
        onTap: solved || state.pending != null
            ? null
            : () => ref.read(connectionsControllerProvider.notifier).placeSelected(group.id),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(group.label, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              if (placed.isEmpty)
                const Text('Tap four words, then tap this group.', style: TextStyle(color: BibleColors.muted))
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final word in placed)
                      ActionChip(
                        label: Text(word),
                        onPressed: solved || state.pending != null
                            ? null
                            : () => ref.read(connectionsControllerProvider.notifier).selectWord(word),
                      ),
                  ],
                ),
              if (solved) ...[
                const SizedBox(height: 8),
                Text(
                  group.evidence.first.reference,
                  key: Key('group-solved-${group.id}'),
                  style: const TextStyle(color: BibleColors.success, fontWeight: FontWeight.w700),
                ),
                Text(group.evidence.first.text, maxLines: 3, overflow: TextOverflow.ellipsis),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
