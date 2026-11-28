import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'bible_theme.dart';
import 'feedback.dart';

enum ChoiceStatus { idle, selected, correct, wrong }

/// The state of one option once an answer may be revealed.
///
/// With no [answer] the tile only shows the pick. The right option is marked
/// even when the player chose another one.
ChoiceStatus choiceStatus({required String option, required String? selected, String? answer, required bool revealed}) {
  if (!revealed || answer == null) return option == selected ? ChoiceStatus.selected : ChoiceStatus.idle;
  if (option == answer) return ChoiceStatus.correct;
  if (option == selected) return ChoiceStatus.wrong;
  return ChoiceStatus.idle;
}

/// A pick-one option. Selected, correct, and wrong each have an icon as well as a colour.
class ChoiceTile extends ConsumerWidget {
  const ChoiceTile({super.key, required this.label, required this.status, this.onTap});

  final String label;
  final ChoiceStatus status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final duration = motionDuration(context, ref, const Duration(milliseconds: 180));
    final (fill, edge, icon, tint, cue) = switch (status) {
      ChoiceStatus.idle => (BibleColors.surface, BibleColors.border, Icons.radio_button_unchecked, BibleColors.muted, ''),
      ChoiceStatus.selected => (BibleColors.primarySoft, BibleColors.primary, Icons.radio_button_checked, BibleColors.primary, 'Selected. '),
      ChoiceStatus.correct => (const Color(0xFFE3F3EA), BibleColors.success, Icons.check_circle, BibleColors.success, 'Correct answer. '),
      ChoiceStatus.wrong => (const Color(0xFFF9E4E7), BibleColors.error, Icons.cancel, BibleColors.error, 'Your answer, not correct. '),
    };
    final marked = status == ChoiceStatus.correct || status == ChoiceStatus.wrong;
    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      selected: status != ChoiceStatus.idle,
      label: '$cue$label',
      onTap: onTap,
      excludeSemantics: true,
      child: AnimatedScale(
        scale: marked ? 1.015 : 1,
        duration: duration,
        child: AnimatedContainer(
          duration: duration,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: edge, width: status == ChoiceStatus.idle ? 1 : 2),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      AnimatedSwitcher(
                        duration: duration,
                        child: Icon(icon, key: ValueKey(icon), color: tint, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          label,
                          style: TextStyle(fontSize: 16, height: 1.3, fontWeight: marked ? FontWeight.w700 : FontWeight.w600, color: BibleColors.ink),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
