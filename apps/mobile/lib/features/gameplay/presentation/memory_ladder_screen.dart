import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../design_system/bible_theme.dart';
import '../domain/memory_ladder.dart';
import '../domain/finish_the_verse.dart';

class MemoryLadderScreen extends ConsumerStatefulWidget {
  const MemoryLadderScreen({super.key});

  @override
  ConsumerState<MemoryLadderScreen> createState() => _MemoryLadderScreenState();
}

class _MemoryLadderScreenState extends ConsumerState<MemoryLadderScreen> {
  VerseQuestion? _verse;
  var _step = 0;
  final _typed = <int, TextEditingController>{};
  final _initials = TextEditingController();
  String? _notice;

  @override
  void dispose() {
    for (final controller in _typed.values) {
      controller.dispose();
    }
    _initials.dispose();
    super.dispose();
  }

  TextEditingController _field(int index) => _typed.putIfAbsent(index, TextEditingController.new);

  @override
  Widget build(BuildContext context) {
    final pack = ref.watch(packProvider);
    final verses = ladderVerses(pack);
    final verse = _verse;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Memory ladder'),
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => verse == null ? context.go('/') : setState(() => _verse = null),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: verse == null
            ? ListView(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
                children: [
                  const Text('Choose a verse. Three steps: read it, hide every other word, then the first letters.'),
                  const SizedBox(height: 12),
                  for (final item in verses)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: OutlinedButton(
                        key: Key('ladder-${item.id}'),
                        onPressed: () => setState(() {
                          _verse = item;
                          _step = 0;
                          _notice = null;
                        }),
                        child: Text(item.reference, textAlign: TextAlign.start),
                      ),
                    ),
                ],
              )
            : _stepView(verse),
      ),
    );
  }

  Widget _stepView(VerseQuestion verse) {
    final words = ladderWords(verse.text);
    if (_step == 0) {
      return ListView(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
        children: [
          Text(verse.reference, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(ladderText(verse.text), key: const Key('ladder-read-text'), style: const TextStyle(fontSize: 18, height: 1.4)),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('ladder-read'),
            onPressed: () => setState(() => _step = 1),
            child: const Text('I have read it'),
          ),
        ],
      );
    }
    if (_step == 1) {
      return ListView(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
        children: [
          const Text('Type the blank for each numbered word. The other words stay on screen.'),
          const SizedBox(height: 12),
          for (var index = 0; index < words.length; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 28,
                    child: Text('${index + 1}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  Expanded(
                    child: index.isEven
                        ? Text(words[index], style: const TextStyle(fontSize: 18))
                        : TextField(
                            key: Key('ladder-word-$index'),
                            controller: _field(index),
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              isDense: true,
                              hintText: 'Word ${index + 1}',
                            ),
                          ),
                  ),
                ],
              ),
            ),
          if (_notice != null) ...[
            const SizedBox(height: 8),
            Text(_notice!, key: const Key('ladder-notice'), style: const TextStyle(color: BibleColors.error)),
          ],
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('ladder-check'),
            onPressed: () {
              final typed = {for (final entry in _typed.entries) entry.key: entry.value.text};
              setState(() {
                if (alternateWordsMatch(words, typed)) {
                  _step = 2;
                  _notice = null;
                } else {
                  _notice = 'Not every hidden word matches yet.';
                }
              });
            },
            child: const Text('Check these words'),
          ),
        ],
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Type the first letter of each word, in order.'),
        const SizedBox(height: 12),
        TextField(
          key: const Key('ladder-initials'),
          controller: _initials,
          decoration: const InputDecoration(labelText: 'First letters'),
        ),
        if (_notice != null) ...[
          const SizedBox(height: 8),
          Text(_notice!, key: const Key('ladder-notice'), style: const TextStyle(color: BibleColors.error)),
        ],
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('ladder-finish'),
          onPressed: () {
            setState(() {
              if (initialsMatch(words, _initials.text)) {
                _step = 3;
                _notice = null;
              } else {
                _notice = 'Those are not the first letters.';
              }
            });
          },
          child: const Text('Check the letters'),
        ),
        if (_step == 3) ...[
          const SizedBox(height: 16),
          Text('You can recall ${verse.reference}.', key: const Key('ladder-done'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(verse.text),
        ],
      ],
    );
  }
}
