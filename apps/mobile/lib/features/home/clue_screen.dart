import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../design_system/bible_theme.dart';
import '../gameplay/domain/clue_draft.dart';

class ClueScreen extends ConsumerStatefulWidget {
  const ClueScreen({super.key});

  @override
  ConsumerState<ClueScreen> createState() => _ClueScreenState();
}

class _ClueScreenState extends ConsumerState<ClueScreen> {
  String _target = 'Ruth';
  String _clue = '';
  String? _message;
  int _saved = 0;

  @override
  Widget build(BuildContext context) {
    final evidence = clueEvidence[_target] ?? '';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Clue Creator'),
        leading: IconButton(tooltip: 'Back', onPressed: () => context.go('/'), icon: const Icon(Icons.arrow_back)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          const Text('A saved clue is a draft on this phone. It is not published and it scores no practice XP.'),
          const SizedBox(height: 12),
          DropdownButton<String>(
            key: const Key('clue-target'),
            value: _target,
            items: [for (final name in clueTargets.keys) DropdownMenuItem(value: name, child: Text(name))],
            onChanged: (value) => setState(() => _target = value ?? _target),
          ),
          Text('Evidence stays $evidence. You cannot replace the verse.'),
          const SizedBox(height: 8),
          TextField(
            key: const Key('clue-text'),
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(hintText: 'Write a clue that does not say the name.'),
            onChanged: (value) => _clue = value,
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('clue-save'),
            onPressed: _save,
            child: const Text('Save draft'),
          ),
          if (_message != null) ...[
            const SizedBox(height: 8),
            Text(_message!, key: const Key('clue-message'), style: const TextStyle(color: BibleColors.muted)),
          ],
          if (_saved > 0) Text('$_saved draft${_saved == 1 ? '' : 's'} on this phone. 0 XP.'),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final problem = clueDraftProblem(clue: _clue, target: _target);
    if (problem != null) {
      setState(() => _message = problem);
      return;
    }
    final store = ref.read(progressStoreProvider);
    final existing = await store.readMeta('clue_drafts');
    final decoded = existing == null || existing.isEmpty ? <Object?>[] : jsonDecode(existing);
    final drafts = decoded is List ? [...decoded] : <Object?>[];
    drafts.add({'target': _target, 'clue': _clue.trim(), 'reference': clueEvidence[_target]});
    await store.writeMeta('clue_drafts', jsonEncode(drafts));
    setState(() {
      _saved = drafts.length;
      _message = 'Saved as a draft. Not published.';
    });
  }
}
