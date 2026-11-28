import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/bible_theme.dart';
import '../../../design_system/choice_tile.dart';
import '../application/local_round_session.dart';
import '../domain/adaptive_duel.dart';
import '../domain/conversation.dart';
import '../domain/local_round.dart';
import '../domain/party.dart';
import '../domain/scene.dart';
import '../domain/word_search.dart';

const _muted = TextStyle(fontSize: 14, height: 1.35, color: BibleColors.muted);

/// How many teams play. Nothing is dealt until the group has said.
class TeamSetup extends ConsumerWidget {
  const TeamSetup({super.key, required this.relay});

  final bool relay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(localRoundControllerProvider.notifier);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('How many teams?', key: Key('team-setup'), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(
          relay
              ? 'Each team gets its own chain of three stages. Pass the phone to a new teammate for every stage.'
              : 'Teams take turns. Pass the phone to the next team after every turn. Each turn has a $partyTurnSeconds second timer.',
          style: const TextStyle(fontSize: 15, height: 1.4),
        ),
        const SizedBox(height: 16),
        for (final count in partyTeamChoices)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FilledButton(
              key: Key('teams-$count'),
              onPressed: () => notifier.setTeams(count),
              child: Text('$count teams'),
            ),
          ),
      ],
    );
  }
}

/// Team scores, with the team holding the phone marked.
class TeamBanner extends StatelessWidget {
  const TeamBanner({super.key, required this.teams, required this.turn});

  final LocalTeams teams;
  final int turn;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${teamName(turn)}: your turn', key: const Key('team-turn'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (var team = 0; team < teams.count; team++)
              Semantics(
                label: '${teamName(team)}, ${teams.scores[team]} points${team == turn ? ', holding the phone' : ''}',
                excludeSemantics: true,
                child: DecoratedBox(
                  key: Key('team-score-$team'),
                  decoration: BoxDecoration(
                    color: team == turn ? BibleColors.primarySoft : BibleColors.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: team == turn ? BibleColors.primary : BibleColors.border),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Text('${teamName(team)} · ${teams.scores[team]}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// The level, the opponent, and the score so far in an adaptive duel.
class DuelBanner extends StatelessWidget {
  const DuelBanner({super.key, required this.duel, required this.marks});

  final DuelState duel;
  final List<LocalMark> marks;

  @override
  Widget build(BuildContext context) {
    final bot = duelBots[duel.level] ?? duelBots[2]!;
    final you = marks.where((mark) => mark.correct).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Level: ${duelLevels[duel.level]}', key: const Key('duel-level'), style: const TextStyle(fontWeight: FontWeight.w700)),
        Text(
          'You $you · ${bot.name} ${duel.botScore(marks.length)}',
          key: const Key('duel-score'),
          style: const TextStyle(fontSize: 15),
        ),
        const Text(
          'The opponent is a bot on this phone, not a person. A win raises the next duel one level and a loss lowers it.',
          style: _muted,
        ),
      ],
    );
  }
}

String duelVerdict({required int level, required int player, required int bot}) {
  final next = nextDuelLevel(level: level, player: player, bot: bot);
  final name = duelLevels[next];
  if (player > bot) return 'You won $player to $bot. The next duel is $name.';
  if (player < bot) return 'The bot won $bot to $player. The next duel is $name.';
  return 'A tie, $player each. The next duel stays at $name.';
}

/// A letter grid played by dragging across a word, or by tapping its first and last letter.
/// The word list below is the way to play without the grid.
class WordSearchBoard extends ConsumerStatefulWidget {
  const WordSearchBoard({super.key, required this.item, required this.state});

  final LocalItem item;
  final LocalState state;

  @override
  ConsumerState<WordSearchBoard> createState() => _WordSearchBoardState();
}

class _WordSearchBoardState extends ConsumerState<WordSearchBoard> {
  bool _listMode = false;
  (int, int)? _from;
  (int, int)? _to;
  final _typed = TextEditingController();

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  (int, int) _cellAt(Offset position, double cell, int size) {
    final row = (position.dy / cell).floor().clamp(0, size - 1);
    final column = (position.dx / cell).floor().clamp(0, size - 1);
    return (row, column);
  }

  Set<String> _previewCells() {
    final from = _from;
    final to = _to;
    if (from == null || to == null) return const {};
    final line = gridLine(from.$1, from.$2, to.$1, to.$2);
    return {for (final (row, column) in line ?? const <(int, int)>[]) '$row,$column'};
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final item = widget.item;
    final grid = gridOfItem(item, state.seed);
    final targets = item.answer.split('|');
    final found = {for (final word in state.typed.split(',')) if (word.isNotEmpty) word};
    final locked = state.pending != null;
    final notifier = ref.read(localRoundControllerProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          container: true,
          label: 'Words to find, ${found.length} of ${targets.length} found',
          child: Wrap(
            key: const Key('word-list'),
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final word in targets)
                Chip(
                  key: Key('word-$word'),
                  avatar: Icon(found.contains(word) ? Icons.check_circle : Icons.radio_button_unchecked, size: 18, color: found.contains(word) ? BibleColors.success : BibleColors.muted),
                  label: Text(
                    word,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      decoration: found.contains(word) ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          key: const Key('word-list-mode'),
          contentPadding: EdgeInsets.zero,
          title: const Text('Use the word list instead of the grid'),
          subtitle: const Text('Read the rows of letters, then type each word you find.', style: _muted),
          value: _listMode,
          onChanged: locked ? null : (value) => setState(() => _listMode = value),
        ),
        if (_listMode)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var row = 0; row < grid.size; row++)
                Semantics(
                  label: 'Row ${row + 1}: ${grid.rows[row].split('').join(' ')}',
                  excludeSemantics: true,
                  child: Text(
                    'Row ${row + 1}: ${grid.rows[row].split('').join(' ')}',
                    key: Key('word-row-$row'),
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 16, height: 1.5),
                  ),
                ),
              const SizedBox(height: 8),
              TextField(
                key: const Key('word-list-input'),
                controller: _typed,
                enabled: !locked,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(labelText: 'A word you found'),
                onSubmitted: (value) {
                  notifier.markWord(value);
                  _typed.clear();
                },
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                key: const Key('word-list-add'),
                onPressed: locked
                    ? null
                    : () {
                        notifier.markWord(_typed.text);
                        _typed.clear();
                      },
                child: const Text('Mark found'),
              ),
            ],
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final cell = (constraints.maxWidth / grid.size).floorToDouble();
              final side = cell * grid.size;
              final preview = _previewCells();
              final anchor = state.path.isEmpty ? null : state.path.first;
              final foundCells = {
                for (final placement in grid.placements)
                  if (found.contains(placement.word)) for (final (row, column) in placement.cells) '$row,$column',
              };
              final missedCells = {
                if (locked)
                  for (final placement in grid.placements)
                    if (!found.contains(placement.word)) for (final (row, column) in placement.cells) '$row,$column',
              };
              return Semantics(
                container: true,
                label: 'Letter grid, ${grid.size} rows by ${grid.size} columns. Turn on the word list to read it by rows.',
                child: ExcludeSemantics(
                  child: Center(
                    child: GestureDetector(
                      key: const Key('word-grid'),
                      behavior: HitTestBehavior.opaque,
                      onTapUp: locked
                          ? null
                          : (details) {
                              final (row, column) = _cellAt(details.localPosition, cell, grid.size);
                              notifier.tapCell(row, column);
                            },
                      onPanDown: locked
                          ? null
                          : (details) => setState(() {
                              _from = _cellAt(details.localPosition, cell, grid.size);
                              _to = _from;
                            }),
                      onPanCancel: () => setState(() {
                        _from = null;
                        _to = null;
                      }),
                      onPanUpdate: locked ? null : (details) => setState(() => _to = _cellAt(details.localPosition, cell, grid.size)),
                      onPanEnd: locked
                          ? null
                          : (_) {
                              final from = _from;
                              final to = _to;
                              setState(() {
                                _from = null;
                                _to = null;
                              });
                              if (from != null && to != null && from != to) notifier.selectLine(from.$1, from.$2, to.$1, to.$2);
                            },
                      child: SizedBox(
                        width: side,
                        height: side,
                        child: Column(
                          children: [
                            for (var row = 0; row < grid.size; row++)
                              Row(
                                children: [
                                  for (var column = 0; column < grid.size; column++)
                                    _cellBox(
                                      key: '$row,$column',
                                      row: row,
                                      column: column,
                                      size: cell,
                                      letter: grid.letter(row, column),
                                      color: missedCells.contains('$row,$column')
                                          ? const Color(0xFFF9E4E7)
                                          : foundCells.contains('$row,$column')
                                          ? const Color(0xFFCFE8DD)
                                          : anchor == '$row,$column' || preview.contains('$row,$column')
                                          ? BibleColors.accent
                                          : BibleColors.surface,
                                    ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        if (locked && grid.placements.any((placement) => !found.contains(placement.word))) ...[
          const SizedBox(height: 8),
          for (final placement in grid.placements)
            if (!found.contains(placement.word))
              Text('${placement.word}: ${placement.describe}', key: Key('word-where-${placement.word}'), style: _muted),
        ],
      ],
    );
  }

  Widget _cellBox({
    required String key,
    required int row,
    required int column,
    required double size,
    required String letter,
    required Color color,
  }) {
    return Container(
      key: Key('cell-$row-$column'),
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, border: Border.all(color: BibleColors.border, width: 0.5)),
      child: Text(letter, style: TextStyle(fontSize: size * 0.5, fontWeight: FontWeight.w700, color: BibleColors.ink)),
    );
  }
}

/// A drawn scene with tap targets, the same objects as a plain list, a notebook, and an inventory.
class SceneBoard extends StatelessWidget {
  const SceneBoard({super.key, required this.item, required this.scene, required this.mech, required this.onInspect, required this.locked});

  final LocalItem item;
  final SceneData scene;
  final LocalMech mech;
  final ValueChanged<String> onInspect;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final opened = [for (final spot in scene.hotspots) if (mech.inspected.contains(spot.id)) spot];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (item.image.isNotEmpty) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: AspectRatio(
              aspectRatio: 1.5,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final height = constraints.maxHeight;
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(item.image, key: const Key('scene-image'), fit: BoxFit.fill, semanticLabel: item.caption),
                      for (var index = 0; index < scene.hotspots.length; index++)
                        Positioned(
                          left: (scene.hotspots[index].x * width - 24).clamp(0, width - 48),
                          top: (scene.hotspots[index].y * height - 24).clamp(0, height - 48),
                          width: 48,
                          height: 48,
                          child: _HotspotButton(
                            spot: scene.hotspots[index],
                            number: index + 1,
                            opened: mech.inspected.contains(scene.hotspots[index].id),
                            locked: !hotspotOpens(scene.hotspots[index], mech.held),
                            onTap: locked ? null : () => onInspect(scene.hotspots[index].id),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        const Text('Objects', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Semantics(
          container: true,
          label: 'Objects in the scene. Each one can be inspected from this list.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final spot in scene.hotspots)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: OutlinedButton.icon(
                    key: Key('object-${spot.id}'),
                    onPressed: locked ? null : () => onInspect(spot.id),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), alignment: Alignment.centerLeft),
                    icon: Icon(
                      mech.inspected.contains(spot.id)
                          ? Icons.check_circle
                          : hotspotOpens(spot, mech.held)
                          ? Icons.search
                          : Icons.lock_outline,
                      size: 20,
                    ),
                    label: Text(spot.label),
                  ),
                ),
            ],
          ),
        ),
        if (scene.inventory.isNotEmpty) ...[
          const SizedBox(height: 8),
          const Text('Inventory', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          if (mech.held.isEmpty)
            const Text('Nothing yet. These are invented props, not scripture.', key: Key('inventory-empty'), style: _muted)
          else
            Wrap(
              key: const Key('inventory'),
              spacing: 8,
              runSpacing: 6,
              children: [for (final id in mech.held) Chip(label: Text(scene.inventory[id] ?? id))],
            ),
        ],
        const SizedBox(height: 8),
        const Text('Notebook', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        if (opened.isEmpty) const Text('No clues yet. Inspect an object.', key: Key('notebook-empty'), style: _muted),
        for (final spot in opened)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: DecoratedBox(
              key: Key('clue-${spot.id}'),
              decoration: BoxDecoration(
                color: BibleColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: spot.fromVerse ? BibleColors.primary : BibleColors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(spot.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(spot.clue, style: const TextStyle(fontSize: 15, height: 1.35)),
                    const SizedBox(height: 4),
                    Text(
                      spot.fromVerse ? 'In the verse · ${spot.reference}' : 'Scenery, not in the verse',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: spot.fromVerse ? BibleColors.primary : BibleColors.muted),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (!scene.unlocked(mech.inspected))
          Text(
            scene.remaining(mech.inspected) == 1 ? 'Open one more clue to unlock the question.' : 'Open ${scene.remaining(mech.inspected)} more clues to unlock the question.',
            key: const Key('scene-locked'),
            style: const TextStyle(fontWeight: FontWeight.w700, color: BibleColors.primary),
          ),
      ],
    );
  }
}

class _HotspotButton extends StatelessWidget {
  const _HotspotButton({required this.spot, required this.number, required this.opened, required this.locked, required this.onTap});

  final SceneHotspot spot;
  final int number;
  final bool opened;
  final bool locked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${spot.label}${opened ? ', inspected' : locked ? ', locked' : ''}',
      excludeSemantics: true,
      onTap: onTap,
      child: FilledButton(
        key: Key('hotspot-${spot.id}'),
        style: FilledButton.styleFrom(
          padding: EdgeInsets.zero,
          shape: const CircleBorder(),
          backgroundColor: opened ? BibleColors.success : (locked ? BibleColors.muted : BibleColors.primary),
          side: const BorderSide(color: BibleColors.surface, width: 2),
        ),
        onPressed: onTap,
        child: FittedBox(
          child: opened ? const Icon(Icons.check, color: BibleColors.surface) : Text('$number', style: const TextStyle(color: BibleColors.surface)),
        ),
      ),
    );
  }
}

/// A limited menu of yes, no, or unknown questions about a hidden answer.
class AskPanel extends StatelessWidget {
  const AskPanel({super.key, required this.plan, required this.asked, required this.locked, required this.onAsk});

  final AskPlan plan;
  final List<String> asked;
  final bool locked;
  final ValueChanged<String> onAsk;

  @override
  Widget build(BuildContext context) {
    final left = plan.limit - asked.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          left == 1 ? '1 question left of ${plan.limit}' : '$left questions left of ${plan.limit}',
          key: const Key('ask-left'),
          style: const TextStyle(fontWeight: FontWeight.w700, color: BibleColors.primary),
        ),
        const SizedBox(height: 8),
        for (final question in plan.questions)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: asked.contains(question.id)
                ? _AnsweredQuestion(question: question)
                : OutlinedButton(
                    key: Key('ask-${question.id}'),
                    onPressed: locked || left <= 0 ? null : () => onAsk(question.id),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), alignment: Alignment.centerLeft),
                    child: Text(question.text, textAlign: TextAlign.left),
                  ),
          ),
        const SizedBox(height: 4),
        const Text('Now name it.', style: TextStyle(fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _AnsweredQuestion extends StatelessWidget {
  const _AnsweredQuestion({required this.question});

  final AskQuestion question;

  @override
  Widget build(BuildContext context) {
    final (icon, color, word) = switch (question.answer) {
      'yes' => (Icons.check_circle, BibleColors.success, 'Yes'),
      'no' => (Icons.cancel, BibleColors.error, 'No'),
      _ => (Icons.help, BibleColors.muted, 'Unknown'),
    };
    return Semantics(
      container: true,
      label: '${question.text} Answer: $word. ${question.reply}',
      excludeSemantics: true,
      child: DecoratedBox(
        key: Key('ask-reply-${question.id}'),
        decoration: BoxDecoration(color: BibleColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: color)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(question.text, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(question.reply.isEmpty ? word : question.reply, style: const TextStyle(height: 1.35)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A fictional witness. Each answer is a line of the verse, word for word.
class InterviewPanel extends StatelessWidget {
  const InterviewPanel({super.key, required this.plan, required this.asked, required this.locked, required this.onAsk});

  final InterviewPlan plan;
  final List<String> asked;
  final bool locked;
  final ValueChanged<String> onAsk;

  @override
  Widget build(BuildContext context) {
    final left = plan.limit - asked.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(plan.witness, key: const Key('witness-name'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        if (plan.intro.isNotEmpty) Text(plan.intro, style: _muted),
        const SizedBox(height: 8),
        Text(
          left == 1 ? '1 question left of ${plan.limit}' : '$left questions left of ${plan.limit}',
          key: const Key('interview-left'),
          style: const TextStyle(fontWeight: FontWeight.w700, color: BibleColors.primary),
        ),
        const SizedBox(height: 8),
        for (final question in plan.questions)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: asked.contains(question.id)
                ? DecoratedBox(
                    key: Key('interview-reply-${question.id}'),
                    decoration: BoxDecoration(color: BibleColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: BibleColors.primary)),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(question.text, style: const TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 2),
                          Text('"${question.reply}"', style: const TextStyle(fontSize: 16, height: 1.4, fontStyle: FontStyle.italic)),
                          Text(question.reference, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: BibleColors.primary)),
                        ],
                      ),
                    ),
                  )
                : OutlinedButton(
                    key: Key('interview-${question.id}'),
                    onPressed: locked || left <= 0 ? null : () => onAsk(question.id),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), alignment: Alignment.centerLeft),
                    child: Text(question.text, textAlign: TextAlign.left),
                  ),
          ),
        const SizedBox(height: 4),
        const Text('Now decide.', style: TextStyle(fontWeight: FontWeight.w700)),
      ],
    );
  }
}

/// Layered riddle hints, shown one at a time on request.
class HintPanel extends StatelessWidget {
  const HintPanel({super.key, required this.hints, required this.shown, required this.locked, required this.onHint});

  final List<String> hints;
  final int shown;
  final bool locked;
  final VoidCallback onHint;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < shown && index < hints.length; index++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text('Hint ${index + 1}: ${hints[index]}', key: Key('riddle-hint-$index'), style: const TextStyle(fontSize: 16, height: 1.4)),
          ),
        if (shown < hints.length)
          OutlinedButton(
            key: const Key('riddle-hint'),
            onPressed: locked ? null : onHint,
            child: Text('Show a hint (${shown + 1} of ${hints.length})'),
          ),
      ],
    );
  }
}

/// A party turn. The prompt stays hidden until the player holding the phone asks to see it.
class PartyTurn extends ConsumerWidget {
  const PartyTurn({super.key, required this.game, required this.item, required this.state});

  final LocalGame game;
  final LocalItem item;
  final LocalState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(localRoundControllerProvider.notifier);
    final locked = state.pending != null;
    final teams = state.teams;
    final team = teams == null ? 0 : teamForTurn(game, state.index, teams.count);
    if (!state.revealed) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            game.mechanic == 'taboo'
                ? '${teamName(team)}: pass the phone to the speaker. Nobody else looks. A person in the room judges the forbidden words.'
                : game.mechanic == 'draw'
                ? '${teamName(team)}: pass the phone to the artist. Nobody else looks. Drawings are not saved.'
                : '${teamName(team)}: pass the phone to the actor. Nobody else looks. No camera, no talking.',
            key: const Key('party-handoff'),
            style: const TextStyle(fontSize: 16, height: 1.4),
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('show-prompt'),
            onPressed: locked ? null : notifier.revealPrompt,
            child: const Text('Show the prompt and start the timer'),
          ),
        ],
      );
    }
    final seconds = ref.watch(partyTurnSecondsProvider);
    final taboo = tabooWords(item);
    final promptText = switch (game.mechanic) {
      'taboo' => item.raw['term'] as String? ?? item.prompt,
      'draw' => item.raw['drawable'] as String? ?? item.prompt,
      _ => item.raw['action'] as String? ?? item.prompt,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PartyTimer(
          key: ValueKey('timer-${item.id}'),
          seconds: seconds,
          running: !locked,
          onExpired: () => notifier.timeUp(),
        ),
        const SizedBox(height: 8),
        Text(promptText, key: const Key('act-prompt'), style: const TextStyle(fontSize: 28, height: 1.3, fontWeight: FontWeight.w700)),
        if (game.mechanic == 'taboo') ...[
          const SizedBox(height: 8),
          const Text('Do not say:', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (var index = 0; index < taboo.length; index++)
                Chip(
                  key: Key('taboo-word-$index'),
                  avatar: const Icon(Icons.block, size: 18, color: BibleColors.error),
                  label: Text(taboo[index], style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
            ],
          ),
        ],
        if (game.mechanic == 'draw') ...[
          const SizedBox(height: 8),
          DrawPad(key: ValueKey('pad-${item.id}'), enabled: !locked),
        ],
        const SizedBox(height: 12),
        ChoiceTile(
          key: const Key('act-got-it'),
          label: 'They got it',
          status: choiceStatus(option: 'got-it', selected: state.selected, revealed: locked),
          onTap: locked ? null : () => notifier.select('got-it'),
        ),
        const SizedBox(height: 8),
        ChoiceTile(
          key: const Key('act-skip'),
          label: 'Skip',
          status: choiceStatus(option: 'skip', selected: state.selected, revealed: locked),
          onTap: locked ? null : () => notifier.select('skip'),
        ),
      ],
    );
  }
}

/// A countdown for one turn. When it reaches zero while a turn is open, [onExpired] runs once.
class PartyTimer extends StatefulWidget {
  const PartyTimer({super.key, required this.seconds, required this.running, required this.onExpired});

  final int seconds;
  final bool running;
  final VoidCallback onExpired;

  @override
  State<PartyTimer> createState() => _PartyTimerState();
}

class _PartyTimerState extends State<PartyTimer> {
  late int _left = widget.seconds;
  Timer? _timer;
  bool _fired = false;

  @override
  void initState() {
    super.initState();
    if (widget.running) _start();
  }

  @override
  void didUpdateWidget(PartyTimer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.running) _timer?.cancel();
  }

  void _start() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() => _left = _left > 0 ? _left - 1 : 0);
      if (_left == 0) {
        timer.cancel();
        if (!_fired) {
          _fired = true;
          widget.onExpired();
        }
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = '${_left ~/ 60}:${(_left % 60).toString().padLeft(2, '0')}';
    return Semantics(
      label: '$_left seconds left',
      excludeSemantics: true,
      child: Row(
        children: [
          Icon(Icons.timer_outlined, color: _left <= 10 ? BibleColors.error : BibleColors.primary),
          const SizedBox(width: 8),
          Text(
            text,
            key: const Key('party-timer'),
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: _left <= 10 ? BibleColors.error : BibleColors.primary),
          ),
        ],
      ),
    );
  }
}

/// A finger drawing pad. Strokes live only in this widget and are gone when the turn ends.
class DrawPad extends StatefulWidget {
  const DrawPad({super.key, required this.enabled});

  final bool enabled;

  @override
  State<DrawPad> createState() => _DrawPadState();
}

class _DrawPadState extends State<DrawPad> {
  final List<List<Offset>> _strokes = [];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: DecoratedBox(
            decoration: BoxDecoration(color: BibleColors.surface, border: Border.all(color: BibleColors.border)),
            child: GestureDetector(
              key: const Key('draw-pad'),
              onPanStart: widget.enabled ? (details) => setState(() => _strokes.add([details.localPosition])) : null,
              onPanUpdate: widget.enabled ? (details) => setState(() => _strokes.last.add(details.localPosition)) : null,
              child: SizedBox(
                height: 240,
                child: CustomPaint(painter: _StrokePainter([for (final stroke in _strokes) [...stroke]]), size: Size.infinite),
              ),
            ),
          ),
        ),
        Row(
          children: [
            TextButton(
              key: const Key('draw-undo'),
              onPressed: widget.enabled && _strokes.isNotEmpty ? () => setState(_strokes.removeLast) : null,
              child: const Text('Undo stroke'),
            ),
            TextButton(
              key: const Key('draw-clear'),
              onPressed: widget.enabled && _strokes.isNotEmpty ? () => setState(_strokes.clear) : null,
              child: const Text('Clear'),
            ),
          ],
        ),
      ],
    );
  }
}

class _StrokePainter extends CustomPainter {
  _StrokePainter(this.strokes);

  final List<List<Offset>> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = BibleColors.ink
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final stroke in strokes) {
      if (stroke.length == 1) {
        canvas.drawCircle(stroke.first, 2, paint..style = PaintingStyle.fill);
        paint.style = PaintingStyle.stroke;
        continue;
      }
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (final point in stroke.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_StrokePainter oldDelegate) => true;
}
