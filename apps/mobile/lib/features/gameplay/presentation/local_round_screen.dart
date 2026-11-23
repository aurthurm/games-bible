import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../scripture/marked_verse.dart';
import '../../together/room_api.dart';
import '../../../design_system/bible_theme.dart';
import '../application/local_round_session.dart';
import '../domain/local_round.dart';
import '../domain/round_rhythm.dart';

class LocalRoundScreen extends ConsumerWidget {
  const LocalRoundScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(localRoundControllerProvider);
    final pack = ref.watch(localRoundPackProvider);
    final game = pack.tryGame(state.gameId);
    final item = state.current;
    if (state.phase == LocalPhase.complete) {
      return Scaffold(
        appBar: AppBar(title: Text(game?.title ?? 'Bible Games')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('${state.sessionXp} practice XP on this device.', style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 16),
              FilledButton(key: const Key('local-home'), onPressed: () => context.go('/'), child: const Text('Back home')),
            ],
          ),
        ),
      );
    }
    if (game == null || item == null) {
      return const Scaffold(body: SafeArea(child: Padding(padding: EdgeInsets.all(20), child: Text('Loading…'))));
    }
    final pending = state.pending;
    return Scaffold(
      appBar: AppBar(
        title: Text(game.title),
        actions: [
          TextButton(
            key: const Key('local-pause'),
            onPressed: () async {
              await ref.read(localRoundControllerProvider.notifier).pause();
              if (context.mounted) context.go('/');
            },
            child: const Text('Pause'),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            key: Key(pending == null ? 'local-submit' : 'local-continue'),
            onPressed: () => pending == null
                ? ref.read(localRoundControllerProvider.notifier).submit()
                : ref.read(localRoundControllerProvider.notifier).continueRound(),
            child: Text(pending == null ? 'Check' : 'Next'),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Text('${state.index + 1} of ${state.items.length}', style: const TextStyle(fontWeight: FontWeight.w700, color: BibleColors.primary)),
          const SizedBox(height: 4),
          Text(item.evidence.first.reference, key: const Key('round-verse'), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(localRoundRule(game.kind), key: const Key('round-rule'), style: const TextStyle(fontSize: 15, height: 1.35)),
          if (game.id == 'journey-through-the-bible') ...[
            const SizedBox(height: 12),
            _JourneyPath(stops: item.options, placed: state.order),
          ],
          const SizedBox(height: 8),
          if (item.image.isNotEmpty) ...[
            _SceneStill(image: item.image),
            if (item.caption.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(item.caption, key: const Key('scene-caption'), style: const TextStyle(fontSize: 14, height: 1.35, color: BibleColors.muted)),
            ],
            const SizedBox(height: 8),
          ],
          if (item.prompt.isNotEmpty) Text(item.prompt, style: const TextStyle(fontSize: 18, height: 1.35, fontWeight: FontWeight.w700)),
          if (item.reflect) ...[
            const SizedBox(height: 8),
            const Text('Your words are not graded.', key: Key('ungraded-note'), style: TextStyle(fontSize: 14, height: 1.35, color: BibleColors.muted)),
            const SizedBox(height: 8),
            TextField(
              key: const Key('reflection'),
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(hintText: 'Optional. Checked only against the supplied verse.'),
              onChanged: pending == null ? ref.read(localRoundControllerProvider.notifier).type : null,
            ),
            const SizedBox(height: 8),
            _WordCheck(gameId: state.gameId, itemId: item.id),
          ],
          if (state.notice != null) ...[
            const SizedBox(height: 8),
            Text(state.notice!, key: const Key('local-notice'), style: const TextStyle(color: BibleColors.error)),
          ],
          if (pending != null) ...[
            const SizedBox(height: 8),
            Text(
              pending.correct ? 'Correct' : (game.kind == LocalKind.act ? 'Skipped' : 'Not this answer.'),
              key: const Key('local-result'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: pending.correct ? BibleColors.success : BibleColors.error),
            ),
            const SizedBox(height: 4),
            Text(item.note),
            for (var evidenceIndex = 0; evidenceIndex < item.evidence.length; evidenceIndex++) ...[
              const SizedBox(height: 6),
              Text(item.evidence[evidenceIndex].reference, style: const TextStyle(fontWeight: FontWeight.w700)),
              if (pending.correct)
                MarkedVerse(
                  key: Key(evidenceIndex == 0 ? 'verse-focus' : 'local-verse-${item.evidence[evidenceIndex].verseId}'),
                  text: item.evidence[evidenceIndex].text,
                  mark: supportingSpan(
                    text: item.evidence[evidenceIndex].text,
                    spanStart: item.evidence[evidenceIndex].spanStart,
                    spanEnd: item.evidence[evidenceIndex].spanEnd,
                    answer: item.answer,
                  ),
                  spanKey: Key(evidenceIndex == 0 ? 'marked-span' : 'marked-span-$evidenceIndex'),
                )
              else
                Text(
                  item.evidence[evidenceIndex].text,
                  key: Key('local-verse-${item.evidence[evidenceIndex].verseId}'),
                  style: scriptureStyle,
                ),
            ],
          ],
          const SizedBox(height: 12),
          ..._body(context, ref, game.kind, item, state),
        ],
      ),
    );
  }

  List<Widget> _body(BuildContext context, WidgetRef ref, LocalKind kind, LocalItem item, LocalState state) {
    final notifier = ref.read(localRoundControllerProvider.notifier);
    final locked = state.pending != null;
    switch (kind) {
      case LocalKind.choose:
        return [
          Semantics(
            container: true,
            label: 'Choices',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var index = 0; index < item.options.length; index++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: OutlinedButton(
                      key: Key('local-choice-$index'),
                      onPressed: locked ? null : () => notifier.select(item.options[index]),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        backgroundColor: state.selected == item.options[index] ? BibleColors.primarySoft : null,
                      ),
                      child: Text(item.options[index]),
                    ),
                  ),
              ],
            ),
          ),
        ];
      case LocalKind.order:
        final bank = _shuffled(item.options, state.seed + state.index).where((option) => !state.order.contains(option));
        return [
          Text(state.order.isEmpty ? 'Tap the earliest event first.' : state.order.join(' · ')),
          const SizedBox(height: 8),
          for (final option in bank)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: OutlinedButton(
                key: Key('local-order-$option'),
                onPressed: locked ? null : () => notifier.toggleOrder(option),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                child: Text(option),
              ),
            ),
        ];
      case LocalKind.type:
        return [
          TextField(
            key: const Key('local-typed'),
            enabled: !locked,
            onChanged: notifier.type,
            decoration: const InputDecoration(labelText: 'Missing word'),
          ),
        ];
      case LocalKind.spell:
        return [
          Text(state.spelled.join(), key: const Key('local-spelled'), style: const TextStyle(fontSize: 28, letterSpacing: 4)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var index = 0; index < state.letters.length; index++)
                if (state.letters[index].isNotEmpty)
                  OutlinedButton(
                    key: Key('local-letter-$index'),
                    onPressed: locked ? null : () => notifier.tapLetter(index),
                    style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
                    child: Text(state.letters[index]),
                  ),
            ],
          ),
          TextButton(onPressed: locked ? null : notifier.undoLetter, child: const Text('Undo letter')),
        ];
      case LocalKind.grid:
        return [
          Text('Find ${item.answer}', style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (var row = 0; row < item.grid.length; row++)
            Row(
              children: [
                for (var column = 0; column < item.grid[row].length; column++)
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: OutlinedButton(
                      key: Key('cell-$row-$column'),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        backgroundColor: state.path.contains('$row,$column') ? BibleColors.primarySoft : null,
                      ),
                      onPressed: locked ? null : () => notifier.tapCell(row, column),
                      child: Text(item.grid[row][column]),
                    ),
                  ),
              ],
            ),
        ];
      case LocalKind.act:
        if (!state.revealed) {
          return [
            Text(
              item.prompt.startsWith('Term:')
                  ? 'Pass the phone to the speaker. The app does not listen. A person in the room judges the forbidden words. No timer.'
                  : item.prompt.startsWith('Draw on paper')
                  ? 'Draw on paper. The app has no canvas. No camera. No timer.'
                  : 'Pass the phone to the actor. No camera. No timer.',
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('show-prompt'),
              onPressed: locked ? null : notifier.revealPrompt,
              child: const Text('Show the prompt'),
            ),
          ];
        }
        return [
          Text(item.prompt, key: const Key('act-prompt'), style: const TextStyle(fontSize: 28, height: 1.3, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          OutlinedButton(
            key: const Key('act-got-it'),
            onPressed: locked ? null : () => notifier.select('got-it'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              backgroundColor: state.selected == 'got-it' ? BibleColors.primarySoft : null,
            ),
            child: const Text('They got it'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            key: const Key('act-skip'),
            onPressed: locked ? null : () => notifier.select('skip'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              backgroundColor: state.selected == 'skip' ? BibleColors.primarySoft : null,
            ),
            child: const Text('Skip'),
          ),
        ];
    }
  }

  List<String> _shuffled(List<String> options, int seed) {
    final copy = [...options];
    final random = Random(seed);
    for (var index = copy.length - 1; index > 0; index--) {
      final swap = random.nextInt(index + 1);
      final current = copy[index];
      copy[index] = copy[swap];
      copy[swap] = current;
    }
    return copy;
  }
}

class _SceneStill extends StatefulWidget {
  const _SceneStill({required this.image});

  final String image;

  @override
  State<_SceneStill> createState() => _SceneStillState();
}

class _SceneStillState extends State<_SceneStill> {
  int? _spot;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            height: 168,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(widget.image, key: const Key('scene-image'), fit: BoxFit.cover),
                Positioned(left: 8, top: 8, child: _spotButton(1)),
                Positioned(right: 8, top: 60, child: _spotButton(2)),
                Positioned(left: 64, bottom: 8, child: _spotButton(3)),
              ],
            ),
          ),
        ),
        if (_spot != null) ...[
          const SizedBox(height: 8),
          Text('Spot $_spot opens this question.', key: const Key('scene-spot'), style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ],
    );
  }

  Widget _spotButton(int number) {
    return SizedBox(
      width: 48,
      height: 48,
      child: FilledButton(
        key: Key('spot-$number'),
        style: FilledButton.styleFrom(
          padding: EdgeInsets.zero,
          backgroundColor: _spot == number ? BibleColors.accent : BibleColors.primary,
        ),
        onPressed: () => setState(() => _spot = number),
        child: FittedBox(child: Text('$number')),
      ),
    );
  }
}

class _JourneyPath extends StatelessWidget {
  const _JourneyPath({required this.stops, required this.placed});

  final List<String> stops;
  final List<String> placed;

  @override
  Widget build(BuildContext context) {
    final marks = journeyMarks(count: stops.length, correctPrefix: correctPrefixLength(stops, placed));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < stops.length; index++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              '${_markLabel(marks[index])} · ${stops[index]}',
              key: Key('journey-step-$index'),
              style: TextStyle(
                fontWeight: marks[index] == StepMark.current ? FontWeight.w700 : FontWeight.w500,
                color: marks[index] == StepMark.locked ? BibleColors.muted : BibleColors.ink,
              ),
            ),
          ),
      ],
    );
  }

  String _markLabel(StepMark mark) {
    return switch (mark) {
      StepMark.finished => 'Finished',
      StepMark.current => 'Current',
      StepMark.locked => 'Locked',
    };
  }
}

class _WordCheck extends ConsumerStatefulWidget {
  const _WordCheck({required this.gameId, required this.itemId});

  final String gameId;
  final String itemId;

  @override
  ConsumerState<_WordCheck> createState() => _WordCheckState();
}

class _WordCheckState extends ConsumerState<_WordCheck> {
  String? _result;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton(
          key: const Key('check-words'),
          onPressed: _check,
          child: const Text('Check my words'),
        ),
        if (_result != null) ...[
          const SizedBox(height: 8),
          Text(_result!, key: const Key('reflect-result'), style: const TextStyle(height: 1.35, color: BibleColors.muted)),
        ],
      ],
    );
  }

  Future<void> _check() async {
    final store = ref.read(progressStoreProvider);
    final url = await roomServerUrl(store);
    final words = ref.read(localRoundControllerProvider).typed.trim();
    if (url.isEmpty) {
      setState(() => _result = 'OpenAI is not configured. Your words are not graded.');
      return;
    }
    try {
      final result = await RoomApi(url).send('POST', '/v1/reflect', body: {
        'gameId': widget.gameId,
        'itemId': widget.itemId,
        'words': words,
      });
      final graded = result['graded'] == true;
      final comment = result['comment'] as String? ?? 'Your words are not graded.';
      final xp = result['xp'];
      setState(() {
        _result = graded ? '$comment Practice XP from your words: $xp.' : comment;
      });
    } on RoomApiException catch (error) {
      setState(() => _result = error.message);
    }
  }
}
