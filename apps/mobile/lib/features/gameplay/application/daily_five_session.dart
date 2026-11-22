import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../domain/daily_five.dart';
import 'find_the_evidence_session.dart';
import 'verse_scramble_session.dart';
import 'who_am_i_session.dart';

final dailyDateProvider = Provider<String>((ref) => isoDate(DateTime.now()));

class DailyGate extends Notifier<bool> {
  @override
  bool build() => false;

  void open() => state = true;

  void close() => state = false;
}

final dailyGateProvider = NotifierProvider<DailyGate, bool>(DailyGate.new);

class DailyFiveController extends Notifier<DailyTrail?> {
  @override
  DailyTrail? build() => null;

  Future<void> open() async {
    final date = ref.read(dailyDateProvider);
    final saved = await ref.read(progressStoreProvider).loadGameCheckpoint(dailyFiveGameId);
    if (saved != null) {
      final existing = DailyTrail.decode(saved);
      if (existing.date == date) {
        state = existing;
        return;
      }
    }
    final trail = buildDailyTrail(
      date: date,
      finish: ref.read(packProvider),
      who: ref.read(whoPackProvider),
      scramble: ref.read(scramblePackProvider),
      evidence: ref.read(evidencePackProvider),
    );
    await ref.read(progressStoreProvider).saveGameCheckpoint(dailyFiveGameId, trail.encode());
    state = trail;
  }

  Future<void> record({required bool correct, required int xpGranted}) async {
    final trail = state;
    if (trail == null) return;
    final next = recordDailyStep(trail, correct: correct, xpGranted: xpGranted);
    if (identical(trail, next)) return;
    final store = ref.read(progressStoreProvider);
    await store.saveGameCheckpoint(dailyFiveGameId, next.encode());
    if (next.completed && !trail.completed) {
      await store.recordPlay(gameId: dailyFiveGameId, xp: next.xp);
    }
    state = next;
  }

  bool identical(DailyTrail left, DailyTrail right) {
    return left.completed == right.completed && left.index == right.index && left.xp == right.xp;
  }
}

final dailyFiveControllerProvider = NotifierProvider<DailyFiveController, DailyTrail?>(
  DailyFiveController.new,
);

class DailyContinueButton extends ConsumerWidget {
  const DailyContinueButton({
    super.key,
    required this.correct,
    required this.xpGranted,
    required this.fallback,
  });

  final bool correct;
  final int xpGranted;
  final Widget fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(dailyGateProvider)) return fallback;
    return FilledButton(
      key: const Key('daily-return'),
      onPressed: () async {
        await ref.read(dailyFiveControllerProvider.notifier).record(correct: correct, xpGranted: xpGranted);
        ref.read(dailyGateProvider.notifier).close();
        if (context.mounted) context.go('/daily');
      },
      child: const Text('Back to Daily Five'),
    );
  }
}

Future<void> leaveToDailyOrHome(WidgetRef ref, BuildContext context, Future<void> Function() pause) async {
  await pause();
  final daily = ref.read(dailyGateProvider);
  if (daily) ref.read(dailyGateProvider.notifier).close();
  if (context.mounted) context.go(daily ? '/daily' : '/');
}

void launchDailyStep(WidgetRef ref, BuildContext context, DailyTrail trail) {
  final step = trail.current;
  if (step == null) return;
  ref.read(dailyGateProvider.notifier).open();
  switch (step.kind) {
    case DailyKind.finish:
      final question = ref.read(packProvider).tryById(step.itemId);
      if (question == null) return;
      ref.read(playControllerProvider.notifier).beginPlaylist(question, seed: trail.seed);
      context.go('/play');
    case DailyKind.who:
      final question = ref.read(whoPackProvider).tryById(step.itemId);
      if (question == null) return;
      ref.read(whoAmIControllerProvider.notifier).beginPlaylist(question, seed: trail.seed);
      context.go('/who');
    case DailyKind.scramble:
      final verse = ref.read(scramblePackProvider).tryById(step.itemId);
      if (verse == null) return;
      ref.read(verseScrambleControllerProvider.notifier).beginPlaylist(verse, seed: trail.seed);
      context.go('/scramble');
    case DailyKind.evidence:
      final item = ref.read(evidencePackProvider).tryById(step.itemId);
      if (item == null) return;
      ref.read(findTheEvidenceControllerProvider.notifier).beginPlaylist(item, seed: trail.seed);
      context.go('/evidence');
  }
}
