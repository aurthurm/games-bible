import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../design_system/bible_theme.dart';
import '../../../design_system/celebration.dart';
import '../application/daily_board_session.dart';
import '../application/daily_five_session.dart';
import '../domain/daily_five.dart';
import '../domain/server_daily.dart';

class DailyFiveScreen extends ConsumerStatefulWidget {
  const DailyFiveScreen({super.key});

  @override
  ConsumerState<DailyFiveScreen> createState() => _DailyFiveScreenState();
}

class _DailyFiveScreenState extends ConsumerState<DailyFiveScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() async {
      await ref.read(dailyFiveControllerProvider.notifier).open();
      final trail = ref.read(dailyFiveControllerProvider);
      if (trail != null) await ref.read(dailyBoardControllerProvider.notifier).open(trail);
      await ref.read(syncServiceProvider)?.flush();
    });
  }

  @override
  Widget build(BuildContext context) {
    final trail = ref.watch(dailyFiveControllerProvider);
    final board = ref.watch(dailyBoardControllerProvider);
    final connectionsOpen = trail != null && trail.completed && board.board != null && !board.done;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Bible Five'),
        leading: IconButton(
          tooltip: 'Home',
          onPressed: () => context.go('/'),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      bottomNavigationBar: trail == null || (trail.completed && !connectionsOpen)
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: connectionsOpen
                    ? FilledButton(
                        key: const Key('daily-connections-play'),
                        onPressed: () => context.go('/daily-connections'),
                        child: const Text('Play Connections'),
                      )
                    : FilledButton(
                        key: const Key('daily-play'),
                        onPressed: () => launchDailyStep(ref, context, trail),
                        child: Text('Play step ${trail.index + 1}'),
                      ),
              ),
            ),
      body: trail == null
          ? const Padding(padding: EdgeInsets.all(20), child: Text('Loading today…'))
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Text(trail.date, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  trail.server
                      ? 'Today\'s shared puzzle. Everyone gets the same five steps and the same Connections board. A missed day is replaced by today.'
                      : 'Five steps from the games already on this device. The same day always deals the same five. A missed day is replaced by today.',
                  key: Key(trail.server ? 'daily-shared' : 'daily-local'),
                  style: const TextStyle(fontSize: 16, height: 1.45),
                ),
                const SizedBox(height: 16),
                for (var index = 0; index < trail.steps.length; index++)
                  _StepRow(index: index, step: trail.steps[index], current: !trail.completed && index == trail.index),
                if (board.board != null || board.result != null)
                  _ConnectionsRow(state: board, ready: trail.completed),
                const SizedBox(height: 8),
                if (trail.completed)
                  Text(
                    'Today is complete. ${trail.xp} practice XP. Playing again does not add more.',
                    key: const Key('daily-complete'),
                    style: const TextStyle(fontSize: 16, height: 1.45),
                  ),
                if (trail.completed) ...[
                  const SizedBox(height: 16),
                  SessionCelebration(title: 'Daily Five finished', xp: trail.xp),
                ],
                if (board.result != null) ...[
                  const SizedBox(height: 16),
                  _ResultPanel(result: board.result!, notice: board.notice),
                ],
              ],
            ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.index, required this.step, required this.current});

  final int index;
  final DailyStep step;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final status = step.done
        ? (step.correct ? 'Done · ${step.xpGranted} XP' : 'Done · 0 XP')
        : (current ? 'Now' : 'Waiting');
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: step.done ? BibleColors.primarySoft : BibleColors.background,
          child: Text('${index + 1}'),
        ),
        title: Text(step.title),
        subtitle: Text(status, key: Key(step.done ? 'daily-done-$index' : 'daily-wait-$index')),
      ),
    );
  }
}

class _ConnectionsRow extends StatelessWidget {
  const _ConnectionsRow({required this.state, required this.ready});

  final DailyBoardState state;
  final bool ready;

  @override
  Widget build(BuildContext context) {
    final solved = state.result?.solved ?? state.replay.solved.length;
    final status = state.done ? 'Done · $solved of 4 groups' : (ready ? 'Now' : 'Waiting');
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: state.done ? BibleColors.primarySoft : BibleColors.background,
          child: const Icon(Icons.grid_view, size: 20),
        ),
        title: const Text('Connections'),
        subtitle: Text(status, key: const Key('daily-connections-status')),
      ),
    );
  }
}

class _ResultPanel extends StatelessWidget {
  const _ResultPanel({required this.result, required this.notice});

  final DailyResult result;
  final String? notice;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Score ${result.score} of ${result.maxScore}',
              key: const Key('daily-score'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Semantics(
              label: 'Share grid. Colours only, no answers.',
              child: Text(result.grid, key: const Key('daily-grid'), style: const TextStyle(fontSize: 18, height: 1.4)),
            ),
            const SizedBox(height: 8),
            Text(
              result.submitted ? 'Sent to today\'s shared puzzle.' : (notice ?? 'Practice result on this phone.'),
              style: const TextStyle(color: BibleColors.muted),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('daily-share'),
              icon: const Icon(Icons.copy),
              label: const Text('Copy to share'),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: result.grid));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copied. No answers in it.')));
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
