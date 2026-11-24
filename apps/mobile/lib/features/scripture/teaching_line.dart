import 'package:material_ui/material_ui.dart';

import '../../design_system/bible_theme.dart';

/// A pack-authored sentence shown after the verse. Nothing is shown when
/// the pack did not supply one.
class TeachingLine extends StatelessWidget {
  const TeachingLine(this.line, {super.key});

  final String? line;

  @override
  Widget build(BuildContext context) {
    final text = line?.trim();
    if (text == null || text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        text,
        key: const Key('teaching-line'),
        style: const TextStyle(fontSize: 16, height: 1.4, color: BibleColors.ink),
      ),
    );
  }
}
