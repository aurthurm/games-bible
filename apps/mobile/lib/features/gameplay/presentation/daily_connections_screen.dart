import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/bible_theme.dart';
import '../application/daily_board_session.dart';
import '../application/daily_five_session.dart';
import '../domain/daily_connections.dart';

const groupColours = [Color(0xFFF2D675), Color(0xFFA5D6A7), Color(0xFF90CAF9), Color(0xFFCE93D8)];
const groupMarks = ['🟨', '🟩', '🟦', '🟪'];

class DailyConnectionsScreen extends ConsumerStatefulWidget {
  const DailyConnectionsScreen({super.key});

  @override
  ConsumerState<DailyConnectionsScreen> createState() => _DailyConnectionsScreenState();
}

class _DailyConnectionsScreenState extends ConsumerState<DailyConnectionsScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() async {
      if (ref.read(dailyFiveControllerProvider) == null) await ref.read(dailyFiveControllerProvider.notifier).open();
      final trail = ref.read(dailyFiveControllerProvider);
      if (trail != null) await ref.read(dailyBoardControllerProvider.notifier).open(trail);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(dailyBoardControllerProvider);
    final board = state.board;
    final controller = ref.read(dailyBoardControllerProvider.notifier);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Connections'),
        leading: IconButton(tooltip: 'Back to Daily Five', onPressed: () => context.go('/daily'), icon: const Icon(Icons.arrow_back)),
      ),
      body: SafeArea(
        child: board == null
            ? Padding(
                padding: const EdgeInsets.all(20),
                child: Text(state.loaded ? 'No Connections board is available today.' : 'Loading today…'),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  Text(board.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  const Text(
                    'Pick four words that share a link. Four mistakes end the board.',
                    style: TextStyle(fontSize: 14, height: 1.35, color: BibleColors.muted),
                  ),
                  const SizedBox(height: 12),
                  _Mistakes(used: state.replay.mistakes),
                  const SizedBox(height: 12),
                  for (final index in _revealed(state)) _GroupRow(index: index, group: board.groups[index]),
                  if (!state.done) _Tiles(state: state),
                  if (state.notice != null) ...[
                    const SizedBox(height: 8),
                    Semantics(
                      liveRegion: true,
                      child: Text(state.notice!, key: const Key('daily-notice'), style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (!state.done) ...[
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(key: const Key('daily-shuffle'), onPressed: controller.shuffle, child: const Text('Shuffle')),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            key: const Key('daily-deselect'),
                            onPressed: state.selected.isEmpty ? null : controller.clearSelection,
                            child: const Text('Clear'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      key: const Key('daily-submit'),
                      onPressed: state.selected.length == 4 ? controller.submitGuess : null,
                      child: Text('Submit ${state.selected.length}/4'),
                    ),
                  ] else
                    FilledButton(
                      key: const Key('daily-connections-done'),
                      onPressed: () => context.go('/daily'),
                      child: const Text('See today\'s result'),
                    ),
                ],
              ),
      ),
    );
  }

  /// Solved groups in the order they were found, then the unsolved ones once the board has failed.
  List<int> _revealed(DailyBoardState state) {
    final shown = [...state.replay.solved];
    if (state.replay.failed) {
      for (var index = 0; index < 4; index++) {
        if (!shown.contains(index)) shown.add(index);
      }
    }
    return shown;
  }
}

class _Mistakes extends StatelessWidget {
  const _Mistakes({required this.used});

  final int used;

  @override
  Widget build(BuildContext context) {
    final left = dailyMaxMistakes - used;
    return Semantics(
      label: 'Mistakes left: $left of $dailyMaxMistakes',
      excludeSemantics: true,
      child: Row(
        children: [
          const Text('Mistakes left ', style: TextStyle(fontWeight: FontWeight.w700, color: BibleColors.primary)),
          for (var index = 0; index < dailyMaxMistakes; index++)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Icon(index < left ? Icons.circle : Icons.circle_outlined, size: 14, color: BibleColors.primary),
            ),
        ],
      ),
    );
  }
}

class _GroupRow extends StatelessWidget {
  const _GroupRow({required this.index, required this.group});

  final int index;
  final DailyBoardGroup group;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '${group.label}: ${group.words.join(', ')}',
      excludeSemantics: true,
      child: Container(
        key: Key('daily-group-$index'),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: groupColours[index], borderRadius: BorderRadius.circular(14)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${groupMarks[index]} ${group.label}', style: const TextStyle(fontWeight: FontWeight.w800, color: BibleColors.ink)),
            const SizedBox(height: 2),
            Text(group.words.join(', '), style: const TextStyle(color: BibleColors.ink)),
            if (group.reference != null) Text(group.reference!, style: const TextStyle(fontSize: 13, color: BibleColors.ink)),
          ],
        ),
      ),
    );
  }
}

class _Tiles extends ConsumerWidget {
  const _Tiles({required this.state});

  final DailyBoardState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(dailyBoardControllerProvider.notifier);
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 8.0;
        final width = (constraints.maxWidth - gap * 3) / 4;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final word in state.remaining)
              SizedBox(
                width: width,
                height: 64,
                child: _WordTile(word: word, selected: state.selected.contains(word), onTap: () => controller.toggle(word)),
              ),
          ],
        );
      },
    );
  }
}

class _WordTile extends StatelessWidget {
  const _WordTile({required this.word, required this.selected, required this.onTap});

  final String word;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: selected ? 'Selected. $word' : word,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected ? BibleColors.primary : BibleColors.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          key: Key('daily-word-$word'),
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: selected ? BibleColors.primary : BibleColors.border, width: selected ? 2 : 1),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (selected) const Icon(Icons.check, size: 14, color: BibleColors.surface),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      word,
                      style: TextStyle(fontWeight: FontWeight.w700, color: selected ? BibleColors.surface : BibleColors.ink),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
