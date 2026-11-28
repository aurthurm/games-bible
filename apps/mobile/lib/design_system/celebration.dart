import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import 'bible_theme.dart';
import 'feedback.dart';
import 'xp_count_up.dart';

/// The top of a results screen: a badge that pops in, the XP counting up, and the day streak.
///
/// [correct] and [total] are optional for games that only report XP.
class SessionCelebration extends ConsumerStatefulWidget {
  const SessionCelebration({
    super.key,
    required this.xp,
    this.title = 'Round complete',
    this.correct,
    this.total,
    this.xpKey,
  });

  final int xp;
  final String title;
  final int? correct;
  final int? total;
  final Key? xpKey;

  @override
  ConsumerState<SessionCelebration> createState() => _SessionCelebrationState();
}

class _SessionCelebrationState extends ConsumerState<SessionCelebration> {
  @override
  void initState() {
    super.initState();
    playFeedback(ref, correct: true);
  }

  bool get _perfect => widget.total != null && widget.total! > 0 && widget.correct == widget.total;

  @override
  Widget build(BuildContext context) {
    final streak = ref.watch(streakProvider).value?.current ?? 0;
    final detail = widget.total == null ? '' : '${widget.correct ?? 0} of ${widget.total} correct';
    final streakLine = streak > 0 ? '$streak-day streak' : '';
    final spoken = [widget.title, if (detail.isNotEmpty) detail, '${widget.xp} practice XP', if (streakLine.isNotEmpty) streakLine].join('. ');
    return Semantics(
      liveRegion: true,
      container: true,
      label: spoken,
      excludeSemantics: true,
      child: Column(
        key: const Key('celebration'),
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: motionDuration(context, ref, const Duration(milliseconds: 600)),
            curve: Curves.elasticOut,
            builder: (context, t, child) => Transform.scale(scale: t.clamp(0.0, 1.4), child: child),
            child: CircleAvatar(
              radius: 36,
              backgroundColor: _perfect ? BibleColors.accent : BibleColors.primarySoft,
              child: Icon(_perfect ? Icons.emoji_events : Icons.check, size: 40, color: _perfect ? BibleColors.ink : BibleColors.primary),
            ),
          ),
          const SizedBox(height: 12),
          Text(widget.title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          if (detail.isNotEmpty) Text(detail, key: const Key('celebration-score'), style: const TextStyle(fontSize: 16, color: BibleColors.muted)),
          const SizedBox(height: 4),
          XpCountUp(
            key: widget.xpKey,
            value: widget.xp,
            format: (shown) => '$shown practice XP',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          if (streakLine.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.local_fire_department, color: BibleColors.accent, size: 20),
                const SizedBox(width: 4),
                Text(streakLine, key: const Key('celebration-streak'), style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
