import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'bible_theme.dart';
import 'feedback.dart';
import 'xp_count_up.dart';

/// The reveal after one answer: a verdict with an icon, the XP, then the teaching content.
///
/// Showing the card fires the haptic and click, and the verdict is read out
/// as a live region.
class ResultCard extends ConsumerStatefulWidget {
  const ResultCard({
    super.key,
    required this.correct,
    required this.title,
    this.titleKey,
    this.xpGranted,
    this.duplicate = false,
    this.children = const [],
  });

  final bool correct;
  final String title;
  final Key? titleKey;

  /// Null when the screen does not award XP for this answer.
  final int? xpGranted;
  final bool duplicate;
  final List<Widget> children;

  @override
  ConsumerState<ResultCard> createState() => _ResultCardState();
}

class _ResultCardState extends ConsumerState<ResultCard> {
  @override
  void initState() {
    super.initState();
    playFeedback(ref, correct: widget.correct);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.maybeOf(context)?.position.ensureVisible(
        context.findRenderObject()!,
        duration: motionDuration(context, ref),
        alignment: 0.5,
      );
    });
  }

  String get _xpLine {
    final xp = widget.xpGranted;
    if (xp == null) return '';
    if (widget.duplicate) return 'Already recorded. No additional XP.';
    return 'Practice XP recorded: $xp.';
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.correct ? BibleColors.success : BibleColors.error;
    final xp = widget.xpGranted ?? 0;
    final spoken = [widget.correct ? 'Correct' : widget.title, if (widget.xpGranted != null) _xpLine].join('. ');
    final duration = motionDuration(context, ref, const Duration(milliseconds: 260));
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOut,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, (1 - t) * 12), child: child),
      ),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                liveRegion: true,
                label: spoken,
                excludeSemantics: true,
                child: Row(
                  children: [
                    Icon(widget.correct ? Icons.check_circle : Icons.cancel, color: color),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.title,
                        key: widget.titleKey,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: color),
                      ),
                    ),
                    if (xp > 0 && !widget.duplicate)
                      DecoratedBox(
                        decoration: BoxDecoration(color: BibleColors.primarySoft, borderRadius: BorderRadius.circular(999)),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          child: XpCountUp(
                            value: xp,
                            format: (shown) => '+$shown XP',
                            style: const TextStyle(fontWeight: FontWeight.w700, color: BibleColors.primary),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (widget.xpGranted != null) ...[
                const SizedBox(height: 8),
                Text(_xpLine),
              ],
              if (widget.children.isNotEmpty) const SizedBox(height: 8),
              ...widget.children,
            ],
          ),
        ),
      ),
    );
  }
}
