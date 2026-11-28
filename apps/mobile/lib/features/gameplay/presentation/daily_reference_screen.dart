import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../design_system/bible_theme.dart';
import '../domain/daily_reference.dart';

class DailyReferenceScreen extends ConsumerStatefulWidget {
  const DailyReferenceScreen({super.key});

  @override
  ConsumerState<DailyReferenceScreen> createState() => _DailyReferenceScreenState();
}

class _DailyReferenceScreenState extends ConsumerState<DailyReferenceScreen> {
  final _book = TextEditingController();
  final _chapter = TextEditingController();
  final _verse = TextEditingController();
  final _guesses = <ReferenceAttempt>[];
  String? _hint;

  @override
  void dispose() {
    _book.dispose();
    _chapter.dispose();
    _verse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pack = ref.watch(packProvider);
    final question = dailyVerse(pack, DateTime.now());
    final solved = _guesses.any((guess) => referenceMatches(question, guess));
    final finished = solved || _guesses.length >= 5;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily reference'),
        leading: IconButton(tooltip: 'Back', onPressed: () => context.go('/'), icon: const Icon(Icons.arrow_back)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Guess ${5 - _guesses.length} left today.', style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(question.text, key: const Key('daily-verse'), style: const TextStyle(fontSize: 18, height: 1.4)),
            const SizedBox(height: 12),
            TextField(key: const Key('daily-book'), controller: _book, enabled: !finished, decoration: const InputDecoration(labelText: 'Book')),
            TextField(
              key: const Key('daily-chapter'),
              controller: _chapter,
              enabled: !finished,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Chapter'),
            ),
            TextField(
              key: const Key('daily-verse-number'),
              controller: _verse,
              enabled: !finished,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Verse'),
            ),
            if (_hint != null) ...[
              const SizedBox(height: 8),
              Text(_hint!, key: const Key('daily-hint'), style: const TextStyle(color: BibleColors.primary)),
            ],
            const SizedBox(height: 16),
            if (!finished)
              FilledButton(
                key: const Key('daily-guess'),
                onPressed: () {
                  final chapter = int.tryParse(_chapter.text.trim());
                  final verse = int.tryParse(_verse.text.trim());
                  if (_book.text.trim().isEmpty || chapter == null || verse == null) {
                    setState(() => _hint = 'Enter a book, a chapter, and a verse.');
                    return;
                  }
                  final guess = ReferenceAttempt(book: _book.text.trim(), chapter: chapter, verse: verse);
                  setState(() {
                    _guesses.add(guess);
                    _hint = referenceHint(question, guess);
                  });
                },
                child: const Text('Guess'),
              ),
            if (finished) ...[
              Text(
                solved ? 'That is the reference.' : 'The reference is ${question.reference}.',
                key: const Key('daily-reveal'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(question.reference),
            ],
          ],
        ),
      ),
    );
  }
}
