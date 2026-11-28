import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../domain/section_guess.dart';

class SectionGuessScreen extends ConsumerStatefulWidget {
  const SectionGuessScreen({super.key});

  @override
  ConsumerState<SectionGuessScreen> createState() => _SectionGuessScreenState();
}

class _SectionGuessScreenState extends ConsumerState<SectionGuessScreen> {
  final _answers = <String, String>{};
  var _reviewed = false;

  @override
  Widget build(BuildContext context) {
    final questions = sectionQuestions(ref.watch(packProvider));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Section guess'),
        leading: IconButton(tooltip: 'Back', onPressed: () => context.go('/'), icon: const Icon(Icons.arrow_back)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Answer any verse. Review shows the section at the end.'),
            const SizedBox(height: 12),
            for (final question in questions) ...[
              Text(question.prompt, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in question.options)
                    ChoiceChip(
                      key: Key('section-${question.id}-$option'),
                      label: Text(option),
                      selected: _answers[question.id] == option,
                      onSelected: _reviewed
                          ? null
                          : (_) => setState(() => _answers[question.id] = option),
                    ),
                ],
              ),
              if (_reviewed) ...[
                const SizedBox(height: 4),
                Text(
                  _answers[question.id] == question.answer ? 'Correct. ${question.note}' : 'Not this section. ${question.note}',
                  key: Key('section-note-${question.id}'),
                ),
              ],
              const SizedBox(height: 16),
            ],
            if (!_reviewed)
              FilledButton(
                key: const Key('section-review'),
                onPressed: () => setState(() => _reviewed = true),
                child: const Text('Review sections'),
              ),
          ],
        ),
      ),
    );
  }
}
