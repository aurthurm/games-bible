import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/bible_theme.dart';
import '../application/daily_five_session.dart';
import '../domain/daily_five.dart';

class DailyFiveScreen extends ConsumerStatefulWidget {
  const DailyFiveScreen({super.key});

  @override
  ConsumerState<DailyFiveScreen> createState() => _DailyFiveScreenState();
}

class _DailyFiveScreenState extends ConsumerState<DailyFiveScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() => ref.read(dailyFiveControllerProvider.notifier).open());
  }

  @override
  Widget build(BuildContext context) {
    final trail = ref.watch(dailyFiveControllerProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Bible Five'),
        leading: IconButton(
          tooltip: 'Home',
          onPressed: () => context.go('/'),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      bottomNavigationBar: trail == null || trail.completed
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: FilledButton(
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
                const Text(
                  'Five steps from the games already on this device. The same day always deals the same five. A missed day is not for sale.',
                  style: TextStyle(fontSize: 16, height: 1.45),
                ),
                const SizedBox(height: 16),
                for (var index = 0; index < trail.steps.length; index++)
                  _StepRow(index: index, step: trail.steps[index], current: !trail.completed && index == trail.index),
                const SizedBox(height: 8),
                if (trail.completed)
                  Text(
                    'Today is complete. ${trail.xp} practice XP. Playing again does not add more.',
                    key: const Key('daily-complete'),
                    style: const TextStyle(fontSize: 16, height: 1.45),
                  ),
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
