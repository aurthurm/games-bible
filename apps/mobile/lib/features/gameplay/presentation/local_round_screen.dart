import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../scripture/marked_verse.dart';
import '../../together/room_api.dart';
import '../../../design_system/bible_theme.dart';
import '../../../design_system/celebration.dart';
import '../../../design_system/choice_tile.dart';
import '../../../design_system/feedback.dart';
import '../../../design_system/result_card.dart';
import '../../../design_system/round_progress.dart';
import '../application/local_round_session.dart';
import '../domain/conversation.dart';
import '../domain/local_round.dart';
import '../domain/option_order.dart';
import '../domain/party.dart';
import '../domain/round_rhythm.dart';
import '../domain/scene.dart';
import 'local_round_panels.dart';

class LocalRoundScreen extends ConsumerWidget {
  const LocalRoundScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(localRoundControllerProvider);
    final pack = ref.watch(localRoundPackProvider);
    final game = pack.tryGame(state.gameId);
    final item = state.current;
    if (state.reviewed || state.phase == LocalPhase.complete) {
      return Scaffold(
        appBar: AppBar(
          title: Text(game?.title ?? 'Bible Games'),
          actions: [
            if (state.reviewed)
              TextButton(
                key: const Key('local-pause'),
                onPressed: () async {
                  await ref.read(localRoundControllerProvider.notifier).pause();
                  if (context.mounted) context.go('/');
                },
                child: const Text('Save and leave'),
              ),
          ],
        ),
        body: SafeArea(child: _RoundEnd(state: state)),
      );
    }
    if (state.browsing && state.duel == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(game?.title ?? 'Bible Games'),
          actions: [
            TextButton(
              key: const Key('local-pause'),
              onPressed: () async {
                await ref.read(localRoundControllerProvider.notifier).pause();
                if (context.mounted) context.go('/');
              },
              child: const Text('Save and leave'),
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Pick any question. Save it, then open another. Review shows the answers when you choose, not after each one.',
                style: TextStyle(fontSize: 15, height: 1.4),
              ),
              if (state.gameId == 'bible-crossword') ...[
                const SizedBox(height: 8),
                const Text(
                  'These clues are one crossword. Save each answer, then review the whole puzzle.',
                  style: TextStyle(fontSize: 14, height: 1.35, color: BibleColors.muted),
                ),
              ],
              const SizedBox(height: 8),
              const Text(
                'Save and leave keeps this set on the phone. Open the game from home to continue.',
                style: TextStyle(fontSize: 14, height: 1.35, color: BibleColors.muted),
              ),
              if (state.notice != null) ...[
                const SizedBox(height: 8),
                Text(state.notice!, key: const Key('local-notice')),
              ],
              const SizedBox(height: 12),
              for (var index = 0; index < state.items.length; index++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OutlinedButton(
                    key: Key('question-$index'),
                    onPressed: () => ref.read(localRoundControllerProvider.notifier).openQuestion(index),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), alignment: Alignment.centerLeft),
                    child: Text(
                      '${index + 1}. ${state.items[index].prompt.isEmpty ? state.items[index].evidence.first.reference : state.items[index].prompt}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              FilledButton(
                key: const Key('local-review'),
                onPressed: () => ref.read(localRoundControllerProvider.notifier).review(),
                child: Text('Review ${state.drafts.length} saved'),
              ),
            ],
          ),
        ),
      );
    }
    if (game == null || item == null) {
      return const Scaffold(body: SafeArea(child: Padding(padding: EdgeInsets.all(20), child: Text('Loading…'))));
    }
    final pending = state.pending;
    final deferred = revealsAtReview(state.gameId);
    final last = state.index + 1 >= state.items.length;
    final teams = state.teams;
    if (teams != null && !teams.ready) {
      return Scaffold(
        appBar: AppBar(title: Text(game.title)),
        body: SafeArea(child: TeamSetup(relay: game.mechanic == 'relay')),
      );
    }
    final scene = sceneOf(item);
    final askPlan = askPlanOf(item);
    final interview = interviewPlanOf(item);
    final hints = hintsOf(item);
    final party = game.kind == LocalKind.act;
    final sceneLocked = scene != null && !scene.unlocked(state.mech.inspected);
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
            child: const Text('Save and leave'),
          ),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            key: Key(pending == null ? 'local-submit' : 'local-continue'),
            onPressed: () {
              final notifier = ref.read(localRoundControllerProvider.notifier);
              if (pending != null) {
                notifier.continueRound();
              } else if (deferred) {
                notifier.saveAnswer();
              } else {
                notifier.submit();
              }
            },
            child: Text(pending != null ? (last ? 'See results' : 'Next') : (deferred ? 'Save answer' : 'Check')),
          ),
        ),
      ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          RoundProgress(index: state.index, total: state.items.length),
          const SizedBox(height: 4),
          if (state.duel != null) ...[
            DuelBanner(duel: state.duel!, marks: state.marks),
            const SizedBox(height: 4),
          ],
          if (teams != null) ...[
            TeamBanner(teams: teams, turn: teamForTurn(game, state.index, teams.count)),
            const SizedBox(height: 4),
          ],
          if (pending != null) Text(item.evidence.first.reference, key: const Key('round-verse'), style: Theme.of(context).textTheme.titleLarge),
          if (deferred)
            TextButton(
              key: const Key('local-questions'),
              onPressed: () => ref.read(localRoundControllerProvider.notifier).showQuestions(),
              child: const Text('All questions'),
            ),
          const SizedBox(height: 4),
          Text(_rule(game, item, state.index), key: const Key('round-rule'), style: const TextStyle(fontSize: 15, height: 1.35)),
          if (game.id == 'journey-through-the-bible') ...[
            const SizedBox(height: 12),
            _JourneyPath(stops: item.options, placed: state.order),
          ],
          const SizedBox(height: 8),
          if (scene == null && item.image.isNotEmpty) ...[
            _ScenePicture(image: item.image),
            const SizedBox(height: 8),
          ],
          if (item.image.isNotEmpty && item.caption.isNotEmpty) ...[
            Text(item.caption, key: const Key('scene-caption'), style: const TextStyle(fontSize: 14, height: 1.35, color: BibleColors.muted)),
            const SizedBox(height: 8),
          ],
          if (item.raw['showPassage'] == true) ...[
            for (final verse in item.evidence)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('${verse.reference}  ${verse.text}', key: Key('passage-${verse.verseId}'), style: scriptureStyle),
              ),
            const SizedBox(height: 8),
          ],
          if (item.prompt.isNotEmpty && !(game.kind == LocalKind.act && !state.revealed)) Text(item.prompt, style: const TextStyle(fontSize: 18, height: 1.35, fontWeight: FontWeight.w700)),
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
          const SizedBox(height: 12),
          if (scene != null) ...[
            SceneBoard(
              item: item,
              scene: scene,
              mech: state.mech,
              locked: pending != null,
              onInspect: ref.read(localRoundControllerProvider.notifier).inspect,
            ),
            const SizedBox(height: 12),
          ],
          if (askPlan != null) ...[
            AskPanel(plan: askPlan, asked: state.mech.asked, locked: pending != null, onAsk: ref.read(localRoundControllerProvider.notifier).askQuestion),
            const SizedBox(height: 8),
          ],
          if (interview != null) ...[
            InterviewPanel(plan: interview, asked: state.mech.asked, locked: pending != null, onAsk: ref.read(localRoundControllerProvider.notifier).askQuestion),
            const SizedBox(height: 8),
          ],
          if (hints.isNotEmpty) ...[
            HintPanel(hints: hints, shown: state.mech.hints, locked: pending != null, onHint: ref.read(localRoundControllerProvider.notifier).revealHint),
            const SizedBox(height: 8),
          ],
          if (party)
            PartyTurn(game: game, item: item, state: state)
          else if (!sceneLocked)
            ..._body(context, ref, game, item, state),
          if (pending != null) ...[
            const SizedBox(height: 8),
            ResultCard(
              key: ValueKey('result-${item.id}'),
              correct: pending.correct,
              title: pending.correct ? 'Correct' : (game.kind == LocalKind.act ? 'Skipped' : (game.kind == LocalKind.grid ? 'Not every word found.' : 'Not this answer.')),
              titleKey: const Key('local-result'),
              xpGranted: pending.xpGranted,
              duplicate: pending.duplicate,
              children: _evidence(item, pending),
            ),
          ],
        ],
      ),
    );
  }

  String _rule(LocalGame game, LocalItem item, int index) {
    return switch (game.mechanic) {
      'word-search' => 'Find every word on the list. Drag across a word, or tap its first and last letter.',
      'ask' => 'Ask your questions, read the answers, then choose who or what it is.',
      'interview' => 'Question the witness, read the verse lines, then decide.',
      'scene' => 'Inspect the objects, read the clues, then answer.',
      'journey' => 'Tap the stops to read them, then put them in the order the book tells them.',
      'riddle' => 'Read the riddle. Ask for a hint if you want one.',
      'duel' => 'Answer each question. The bot answers too.',
      'relay' => 'Teammate ${relayStageOf(item, index)}: take the phone. ${item.raw['stageLabel'] ?? ''}',
      'taboo' => 'A person in the room judges the forbidden words.',
      'charades' => 'Act in silence. The team guesses.',
      'draw' => 'Draw with a finger. The team guesses.',
      'quest' => '${item.raw['character'] ?? 'Character'}, episode ${item.raw['episode'] ?? ''}.',
      _ => localRoundRule(game.kind),
    };
  }

  List<Widget> _evidence(LocalItem item, LocalOutcome pending) {
    final cited = <LocalEvidence>[];
    for (final verse in item.evidence) {
      if (!cited.any((seen) => seen.verseId == verse.verseId)) cited.add(verse);
    }
    return [
      Text(item.note),
      if (pending.correct && item.raw['journal'] is String) ...[
        const SizedBox(height: 6),
        Text('Journal entry: ${item.raw['journal']}', key: const Key('journal-entry'), style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
      for (var evidenceIndex = 0; evidenceIndex < cited.length; evidenceIndex++) ...[
        const SizedBox(height: 6),
        Text(cited[evidenceIndex].reference, style: const TextStyle(fontWeight: FontWeight.w700)),
        if (pending.correct)
          MarkedVerse(
            key: Key(evidenceIndex == 0 ? 'verse-focus' : 'local-verse-${cited[evidenceIndex].verseId}'),
            text: cited[evidenceIndex].text,
            mark: supportingSpan(
              text: cited[evidenceIndex].text,
              spanStart: cited[evidenceIndex].spanStart,
              spanEnd: cited[evidenceIndex].spanEnd,
              answer: item.answer,
            ),
            spanKey: Key(evidenceIndex == 0 ? 'marked-span' : 'marked-span-$evidenceIndex'),
          )
        else
          Text(
            cited[evidenceIndex].text,
            key: Key('local-verse-${cited[evidenceIndex].verseId}'),
            style: scriptureStyle,
          ),
      ],
    ];
  }

  List<Widget> _body(BuildContext context, WidgetRef ref, LocalGame game, LocalItem item, LocalState state) {
    final notifier = ref.read(localRoundControllerProvider.notifier);
    final locked = state.pending != null;
    switch (game.kind) {
      case LocalKind.choose:
        final options = shuffledOptions(item.options, state.seed + state.index);
        return [
          Semantics(
            container: true,
            label: 'Choices',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var index = 0; index < options.length; index++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: ChoiceTile(
                      key: Key('local-choice-$index'),
                      label: options[index],
                      status: choiceStatus(option: options[index], selected: state.selected, answer: item.answer, revealed: locked),
                      onTap: locked ? null : () => notifier.select(options[index]),
                    ),
                  ),
              ],
            ),
          ),
        ];
      case LocalKind.order:
        final bank = shuffledOptions(item.options, state.seed + state.index).where((option) => !state.order.contains(option));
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
        return [WordSearchBoard(item: item, state: state)];
      case LocalKind.act:
        return const [];
    }
  }
}

class _ScenePicture extends StatelessWidget {
  const _ScenePicture({required this.image});

  final String image;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 168,
        width: double.infinity,
        child: Image.asset(image, key: const Key('scene-image'), fit: BoxFit.cover),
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
    final prefix = correctPrefixLength(stops, placed);
    final marks = journeyMarks(count: stops.length, correctPrefix: prefix);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < stops.length; index++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              '${_markLabel(marks[index])} · ${index < prefix ? stops[index] : 'Stop ${index + 1}'}',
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
      final api = RoomApi(url);
      final body = {'gameId': widget.gameId, 'itemId': widget.itemId, 'words': words};
      Map<String, Object?> result;
      try {
        result = await api.send('POST', '/v1/reflect', token: await playerToken(store, api), body: body);
      } on RoomApiException catch (error) {
        if (error.statusCode != 401) rethrow;
        result = await api.send('POST', '/v1/reflect', token: await playerToken(store, api, renew: true), body: body);
      }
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

class _RoundEnd extends ConsumerWidget {
  const _RoundEnd({required this.state});

  final LocalState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final marks = state.marks;
    final right = marks.where((mark) => mark.correct).length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SessionCelebration(
          xp: state.sessionXp,
          correct: marks.isEmpty ? null : right,
          total: marks.isEmpty ? null : state.items.length,
          xpKey: const Key('local-xp'),
        ),
        if (state.teams != null && state.teams!.ready) ...[
          const SizedBox(height: 8),
          _TeamResult(teams: state.teams!),
        ],
        if (state.duel != null && marks.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            duelVerdict(
              level: state.duel!.level,
              player: right,
              bot: state.duel!.botScore(marks.length),
            ),
            key: const Key('duel-verdict'),
            style: const TextStyle(fontSize: 16, height: 1.4, fontWeight: FontWeight.w700),
          ),
        ],
        if (_journal(state).isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text('Journal', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          for (final entry in _journal(state)) Padding(padding: const EdgeInsets.only(top: 4), child: Text(entry, style: const TextStyle(height: 1.4))),
        ],
        if (marks.isNotEmpty) ...[
          const SizedBox(height: 8),
          ExpansionTile(
            key: const Key('local-answers'),
            title: const Text('Review answers', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            initiallyExpanded: state.reviewed,
            expansionAnimationStyle: motionOn(context, ref) ? null : AnimationStyle.noAnimation,
            shape: const Border(),
            collapsedShape: const Border(),
            tilePadding: EdgeInsets.zero,
            childrenPadding: EdgeInsets.zero,
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final mark in marks) _ReviewRow(items: state.items, mark: mark),
            ],
          ),
        ],
        const SizedBox(height: 16),
        FilledButton(key: const Key('local-home'), onPressed: () => context.go('/'), child: const Text('Back home')),
      ],
    );
  }
}

List<String> _journal(LocalState state) {
  return [
    for (final mark in state.marks)
      if (mark.correct)
        for (final item in state.items)
          if (item.id == mark.itemId && item.raw['journal'] is String) item.raw['journal'] as String,
  ];
}

class _TeamResult extends StatelessWidget {
  const _TeamResult({required this.teams});

  final LocalTeams teams;

  @override
  Widget build(BuildContext context) {
    final leaders = leadingTeams(teams.scores);
    final headline = leaders.length == 1 ? '${teamName(leaders.first)} wins.' : 'A tie between ${leaders.map(teamName).join(' and ')}.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(headline, key: const Key('team-winner'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        for (var team = 0; team < teams.count; team++)
          Text('${teamName(team)}: ${teams.scores[team]}', key: Key('team-final-$team'), style: const TextStyle(fontSize: 16)),
      ],
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.items, required this.mark});

  final List<LocalItem> items;
  final LocalMark mark;

  @override
  Widget build(BuildContext context) {
    final item = items.where((entry) => entry.id == mark.itemId).firstOrNull;
    if (item == null) return const SizedBox.shrink();
    final heading = mark.unanswered
        ? 'Not answered'
        : mark.correct
        ? 'Correct'
        : 'Not this answer';
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.prompt.isEmpty ? item.evidence.first.reference : item.prompt, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(mark.correct ? Icons.check_circle : Icons.cancel, size: 18, color: mark.correct ? BibleColors.success : BibleColors.error),
              const SizedBox(width: 6),
              Text(heading, style: TextStyle(color: mark.correct ? BibleColors.success : BibleColors.error)),
            ],
          ),
          if (!mark.unanswered) ...[
            const SizedBox(height: 4),
            Text(item.note),
            Text(item.evidence.first.reference, style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(item.evidence.first.text),
          ],
        ],
      ),
    );
  }
}
