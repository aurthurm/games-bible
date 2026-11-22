import 'package:material_ui/material_ui.dart';

import '../../design_system/bible_theme.dart';
import '../gameplay/domain/finish_the_verse.dart';

Future<void> showEvidenceSheet({
  required BuildContext context,
  required FinishTheVersePack pack,
  required VerseQuestion question,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: BibleColors.surface,
    builder: (context) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: ListView(
            shrinkWrap: true,
            children: [
              Text(question.reference, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(question.verseId, style: const TextStyle(fontSize: 14, color: BibleColors.muted)),
              const SizedBox(height: 16),
              Text(question.text, style: scriptureStyle),
              const SizedBox(height: 16),
              Text(pack.editionLabel, style: const TextStyle(fontSize: 14, height: 1.4)),
              const SizedBox(height: 8),
              const Text(
                'The wording above is the supplied source text for this verse. It is not a generated quotation. Public distribution of this edition is still unresolved.',
                style: TextStyle(fontSize: 14, height: 1.45, color: BibleColors.muted),
              ),
            ],
          ),
        ),
      );
    },
  );
}
