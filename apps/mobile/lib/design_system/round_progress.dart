import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'bible_theme.dart';
import 'feedback.dart';

/// "2 of 5" with one segment per question. [index] counts from zero.
class RoundProgress extends ConsumerWidget {
  const RoundProgress({super.key, required this.index, required this.total});

  final int index;
  final int total;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final duration = motionDuration(context, ref);
    return Semantics(
      label: 'Question ${index + 1} of $total',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${index + 1} of $total', style: const TextStyle(fontWeight: FontWeight.w700, color: BibleColors.primary)),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var step = 0; step < total; step++) ...[
                if (step > 0) const SizedBox(width: 4),
                Expanded(
                  child: AnimatedContainer(
                    duration: duration,
                    height: 6,
                    decoration: BoxDecoration(
                      color: step <= index ? BibleColors.primary : BibleColors.border,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
