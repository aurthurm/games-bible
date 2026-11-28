import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'feedback.dart';

/// A number that counts up to [value]. It shows the final value at once when motion is off.
class XpCountUp extends ConsumerWidget {
  const XpCountUp({super.key, required this.value, this.format = _plain, this.style});

  final int value;
  final String Function(int value) format;
  final TextStyle? style;

  static String _plain(int value) => '$value';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Semantics(
      label: format(value),
      excludeSemantics: true,
      child: TweenAnimationBuilder<int>(
        tween: IntTween(begin: 0, end: value),
        duration: motionDuration(context, ref, const Duration(milliseconds: 700)),
        curve: Curves.easeOutCubic,
        builder: (context, shown, _) => Text(format(shown), style: style),
      ),
    );
  }
}
