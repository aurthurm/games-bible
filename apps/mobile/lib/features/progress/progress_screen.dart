import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../design_system/bible_theme.dart';
import 'progress_store.dart';

class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final home = ref.watch(homeSnapshotProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Progress'),
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: home.when(
        loading: () => const Padding(padding: EdgeInsets.all(20), child: Text('Loading practice…')),
        error: (error, stack) => const Padding(
          padding: EdgeInsets.all(20),
          child: Text('Progress could not be read on this device.'),
        ),
        data: (snapshot) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('${snapshot.totalXp}', key: const Key('total-xp'), style: Theme.of(context).textTheme.displaySmall),
            const Text('Practice XP on this device', style: TextStyle(fontSize: 16)),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.local_fire_department, color: BibleColors.accent),
                const SizedBox(width: 6),
                Text('${snapshot.streak.current}', key: const Key('streak-days'), style: Theme.of(context).textTheme.headlineSmall),
              ],
            ),
            const Text('Day streak', style: TextStyle(fontSize: 16)),
            Text(_streakHint(snapshot.streak), key: const Key('streak-hint'), style: const TextStyle(fontSize: 14, color: BibleColors.muted)),
            const SizedBox(height: 16),
            Text(
              '${snapshot.cleanRecalls}',
              key: const Key('clean-recalls'),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const Text('Verses recalled cleanly', style: TextStyle(fontSize: 16)),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                key: const Key('settings-link'),
                onPressed: () => context.push('/settings'),
                child: const Text('Sound, haptics, and motion'),
              ),
            ),
            const Text(
              'A verse is recalled cleanly when it was answered correctly without a hint. Practice XP is still granted once per question. A hint lowers that XP, and a miss grants none. The miss is kept, and it does not block a later correct answer. Playing a completed question again keeps the feedback and does not add XP. Nothing here is synced to an account, and it cannot be spent.',
              style: TextStyle(fontSize: 16, height: 1.45, color: BibleColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

String _streakHint(StreakSummary streak) {
  final best = 'Best: ${streak.best} ${streak.best == 1 ? 'day' : 'days'}.';
  if (streak.current == 0) return streak.best == 0 ? 'Play any game today to start one.' : '$best Play today to start again.';
  return streak.playedToday ? best : '$best Play today to keep it going.';
}
