import 'package:material_ui/material_ui.dart';

import '../../design_system/bible_theme.dart';
import '../gameplay/domain/round_rhythm.dart';

/// The supplied verse, with the supporting span marked when one was found.
class MarkedVerse extends StatelessWidget {
  const MarkedVerse({super.key, required this.text, required this.mark, this.spanKey = const Key('marked-span')});

  final String text;
  final VerseMark? mark;
  final Key spanKey;

  @override
  Widget build(BuildContext context) {
    final style = scriptureStyle;
    if (mark == null) return Text(text, style: style);
    final marked = style.copyWith(backgroundColor: BibleColors.accent, fontWeight: FontWeight.w700);
    return Text.rich(
      key: spanKey,
      TextSpan(
        style: style,
        children: [
          TextSpan(text: text.substring(0, mark!.start)),
          TextSpan(text: text.substring(mark!.start, mark!.end), style: marked),
          TextSpan(text: text.substring(mark!.end)),
        ],
      ),
    );
  }
}
