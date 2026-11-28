import 'dart:io';

import 'package:bible_games/app/providers.dart';
import 'package:bible_games/design_system/bible_theme.dart';
import 'package:bible_games/features/gameplay/application/local_round_session.dart';
import 'package:bible_games/features/gameplay/domain/conversation.dart';
import 'package:bible_games/features/gameplay/domain/local_round.dart';
import 'package:bible_games/features/gameplay/domain/scene.dart';
import 'package:bible_games/features/gameplay/domain/word_search.dart';
import 'package:bible_games/features/gameplay/presentation/local_round_screen.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

LocalRoundPack _pack() {
  LocalRoundPack read(String name) => LocalRoundPack.fromJsonString(File('assets/packs/$name').readAsStringSync());
  return read('remaining_p1_v1.json').merge(read('local_p2_v1.json')).merge(read('draft_scenes_v1.json')).merge(read('remaining_modes_v1.json'));
}

Future<ProviderContainer> _open(WidgetTester tester, String gameId, {Size size = const Size(411, 1500), int seconds = 60}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final container = ProviderContainer(
    overrides: [
      localRoundPackProvider.overrideWithValue(_pack()),
      progressStoreProvider.overrideWithValue(MemoryProgressStore()),
      partyTurnSecondsProvider.overrideWithValue(seconds),
    ],
  );
  addTearDown(container.dispose);
  await container.read(localRoundControllerProvider.notifier).start(gameId);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(theme: bibleTheme(), home: const LocalRoundScreen()),
    ),
  );
  await tester.pump();
  return container;
}

LocalState _state(ProviderContainer container) => container.read(localRoundControllerProvider);

Offset _cell(WidgetTester tester, (int, int) cell) => tester.getCenter(find.byKey(Key('cell-${cell.$1}-${cell.$2}')));

void main() {
  testWidgets('word search: tapping the first and last letter, dragging, and the word list all find words', (tester) async {
    final container = await _open(tester, 'word-search');
    final item = _state(container).current!;
    final grid = gridOfItem(item, _state(container).seed);
    final words = item.answer.split('|');
    expect(find.byKey(const Key('word-grid')), findsOneWidget);
    for (final word in words) {
      expect(find.byKey(Key('word-$word')), findsOneWidget);
    }

    final first = grid.placements[0].cells;
    await tester.tapAt(_cell(tester, first.first));
    await tester.pump();
    expect(_state(container).path, ['${first.first.$1},${first.first.$2}']);
    await tester.tapAt(_cell(tester, first.last));
    await tester.pump();
    expect(_state(container).typed.split(','), [words[0]]);

    final second = grid.placements[1].cells;
    final gesture = await tester.startGesture(_cell(tester, second.last));
    final from = _cell(tester, second.last);
    final to = _cell(tester, second.first);
    for (var step = 1; step <= 6; step++) {
      await gesture.moveTo(Offset.lerp(from, to, step / 6)!);
      await tester.pump();
    }
    await gesture.up();
    await tester.pump();
    expect(_state(container).typed.split(','), containsAll([words[0], words[1]]));

    await tester.tap(find.byKey(const Key('word-list-mode')));
    await tester.pump();
    expect(find.byKey(const Key('word-grid')), findsNothing);
    expect(find.byKey(const Key('word-row-0')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('word-list-input')), words[2].toLowerCase());
    await tester.tap(find.byKey(const Key('word-list-add')));
    await tester.pump();
    expect(_state(container).typed.split(','), contains(words[2]));

    await tester.tap(find.byKey(const Key('local-submit')));
    await tester.pump();
    expect(find.byKey(const Key('local-result')), findsOneWidget);
    expect(find.text('Not every word found.'), findsOneWidget);
    final missing = words.where((word) => !_state(container).typed.split(',').contains(word));
    for (final word in missing) {
      expect(find.byKey(Key('word-where-$word')), findsOneWidget);
    }
  });

  testWidgets('word search fits a small phone and every cell is on screen', (tester) async {
    await _open(tester, 'word-search', size: const Size(360, 640));
    final board = tester.getRect(find.byKey(const Key('word-grid')));
    expect(board.width, lessThanOrEqualTo(360));
    expect(board.left, greaterThanOrEqualTo(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a scene shows hotspots on the picture, the same objects as a list, and unlocks the question from the notebook', (tester) async {
    final container = await _open(tester, 'bible-detective');
    final item = _state(container).current!;
    final scene = sceneOf(item)!;
    expect(find.byKey(const Key('scene-image')), findsOneWidget);
    for (final spot in scene.hotspots) {
      expect(find.byKey(Key('hotspot-${spot.id}')), findsOneWidget);
      expect(find.byKey(Key('object-${spot.id}')), findsOneWidget);
    }
    expect(find.byKey(const Key('scene-locked')), findsOneWidget);
    expect(find.byKey(const Key('local-choice-0')), findsNothing);
    expect(find.byKey(const Key('notebook-empty')), findsOneWidget);
    final image = tester.getRect(find.byKey(const Key('scene-image')));
    final spot = scene.hotspots.first;
    final target = tester.getCenter(find.byKey(Key('hotspot-${spot.id}')));
    expect(target.dx, closeTo(image.left + spot.x * image.width, 24));
    expect(target.dy, closeTo(image.top + spot.y * image.height, 24));

    for (final id in scene.need) {
      await tester.tap(find.byKey(Key('hotspot-$id')));
      await tester.pump();
      expect(find.byKey(Key('clue-$id')), findsOneWidget);
    }
    expect(find.byKey(const Key('scene-locked')), findsNothing);
    expect(find.byKey(const Key('local-choice-0')), findsOneWidget);
    expect(find.textContaining('Scenery, not in the verse').evaluate().isNotEmpty || scene.need.every((id) => scene.spot(id)!.fromVerse), isTrue);
    await tester.tap(find.byKey(Key('object-${scene.hotspots.last.id}')));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a locked hotspot says what it needs and the inventory fills as props are picked up', (tester) async {
    final container = await _open(tester, 'escape-the-bible-room');
    final scene = sceneOf(_state(container).current!)!;
    final locked = scene.hotspots.firstWhere((spot) => spot.requires != null);
    expect(find.byKey(const Key('inventory-empty')), findsOneWidget);
    await tester.tap(find.byKey(Key('object-${locked.id}')));
    await tester.pump();
    expect(find.byKey(const Key('local-notice')), findsOneWidget);
    expect(find.byKey(Key('clue-${locked.id}')), findsNothing);
    final giver = scene.hotspots.firstWhere((spot) => spot.gives == locked.requires);
    await tester.tap(find.byKey(Key('object-${giver.id}')));
    await tester.pump();
    expect(find.byKey(const Key('inventory')), findsOneWidget);
    await tester.tap(find.byKey(Key('object-${locked.id}')));
    await tester.pump();
    expect(find.byKey(Key('clue-${locked.id}')), findsOneWidget);
  });

  testWidgets('Ask Twenty Questions shows the answers it gave and how many questions are left', (tester) async {
    final container = await _open(tester, 'yes-no-unknown');
    final plan = askPlanOf(_state(container).current!)!;
    expect(find.byKey(const Key('ask-left')), findsOneWidget);
    expect(find.text('${plan.limit} questions left of ${plan.limit}'), findsOneWidget);
    await tester.tap(find.byKey(Key('ask-${plan.questions.first.id}')));
    await tester.pump();
    expect(find.byKey(Key('ask-reply-${plan.questions.first.id}')), findsOneWidget);
    expect(find.text('${plan.limit - 1} questions left of ${plan.limit}'), findsOneWidget);
    for (final question in plan.questions.skip(1).take(plan.limit - 1)) {
      await tester.tap(find.byKey(Key('ask-${question.id}')));
      await tester.pump();
    }
    expect(find.text('0 questions left of ${plan.limit}'), findsOneWidget);
    final spare = plan.questions[plan.limit];
    expect(tester.widget<OutlinedButton>(find.byKey(Key('ask-${spare.id}'))).onPressed, isNull);
  });

  testWidgets('the witness answers with a verse line and a reference', (tester) async {
    final container = await _open(tester, 'witness-interview');
    final plan = interviewPlanOf(_state(container).current!)!;
    expect(find.byKey(const Key('witness-name')), findsOneWidget);
    await tester.tap(find.byKey(Key('interview-${plan.questions.first.id}')));
    await tester.pump();
    expect(find.byKey(Key('interview-reply-${plan.questions.first.id}')), findsOneWidget);
    expect(find.textContaining(plan.questions.first.reply), findsOneWidget);
    expect(find.text(plan.questions.first.reference), findsOneWidget);
  });

  testWidgets('a riddle shows one more hint each time it is asked', (tester) async {
    await _open(tester, 'reviewed-riddle');
    expect(find.byKey(const Key('riddle-hint-0')), findsNothing);
    await tester.tap(find.byKey(const Key('riddle-hint')));
    await tester.pump();
    expect(find.byKey(const Key('riddle-hint-0')), findsOneWidget);
    expect(find.byKey(const Key('riddle-hint-1')), findsNothing);
    await tester.tap(find.byKey(const Key('riddle-hint')));
    await tester.tap(find.byKey(const Key('riddle-hint')));
    await tester.pump();
    expect(find.byKey(const Key('riddle-hint-2')), findsOneWidget);
    expect(find.byKey(const Key('riddle-hint')), findsNothing);
  });

  testWidgets('Explain It Simply puts the passage on screen before the question is answered', (tester) async {
    final container = await _open(tester, 'explain-it-simply');
    final item = _state(container).current!;
    for (final verse in item.evidence) {
      expect(find.byKey(Key('passage-${verse.verseId}')), findsOneWidget);
    }
    expect(find.byKey(const Key('reflection')), findsOneWidget);
  });

  testWidgets('the duel names its level, its bot, and the score as it goes', (tester) async {
    final container = await _open(tester, 'adaptive-duel');
    expect(find.text('Level: Medium'), findsOneWidget);
    expect(find.textContaining('Practice bot'), findsWidgets);
    expect(find.textContaining('not a person'), findsOneWidget);
    final controller = container.read(localRoundControllerProvider.notifier);
    for (var index = 0; index < 5; index++) {
      controller.select(_state(container).current!.answer);
      await tester.tap(find.byKey(const Key('local-submit')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('local-continue')));
      await tester.pump();
    }
    expect(find.byKey(const Key('duel-verdict')), findsOneWidget);
    expect(find.textContaining('The next duel is'), findsOneWidget);
  });

  testWidgets('party: choose teams, pass the phone, show the prompt, and the timer skips an unfinished turn', (tester) async {
    final container = await _open(tester, 'bible-taboo', seconds: 3);
    expect(find.byKey(const Key('team-setup')), findsOneWidget);
    expect(find.byKey(const Key('act-prompt')), findsNothing);
    await tester.tap(find.byKey(const Key('teams-2')));
    await tester.pump();
    expect(find.text('Team 1: your turn'), findsOneWidget);
    expect(find.byKey(const Key('party-handoff')), findsOneWidget);
    expect(find.byKey(const Key('act-prompt')), findsNothing);
    await tester.tap(find.byKey(const Key('show-prompt')));
    await tester.pump();
    final item = _state(container).current!;
    expect(find.text(item.raw['term'] as String), findsOneWidget);
    expect(find.byKey(const Key('taboo-word-0')), findsOneWidget);
    expect(find.text('0:03'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('0:02'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(find.text('Skipped'), findsOneWidget);
    await tester.tap(find.byKey(const Key('local-continue')));
    await tester.pump();
    expect(find.text('Team 2: your turn'), findsOneWidget);
  });

  testWidgets('party: they got it scores the team, and the end screen names the winner', (tester) async {
    final container = await _open(tester, 'charades');
    await tester.tap(find.byKey(const Key('teams-2')));
    await tester.pump();
    final total = _state(container).items.length;
    for (var turn = 0; turn < total; turn++) {
      await tester.tap(find.byKey(const Key('show-prompt')));
      await tester.pump();
      if (turn.isEven) {
        await tester.tap(find.byKey(const Key('act-got-it')));
      } else {
        await tester.tap(find.byKey(const Key('act-skip')));
      }
      await tester.pump();
      await tester.tap(find.byKey(const Key('local-submit')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('local-continue')));
      await tester.pumpAndSettle();
    }
    expect(find.text('Team 1 wins.'), findsOneWidget);
    expect(find.byKey(const Key('team-final-0')), findsOneWidget);
    expect(find.text('Team 1: ${(total + 1) ~/ 2}'), findsOneWidget);
    expect(find.text('Team 2: 0'), findsOneWidget);
  });

  testWidgets('draw and guess has a pad that takes strokes and clears them', (tester) async {
    await _open(tester, 'draw-and-guess');
    await tester.tap(find.byKey(const Key('teams-2')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('show-prompt')));
    await tester.pump();
    expect(find.byKey(const Key('draw-pad')), findsOneWidget);
    expect(tester.widget<TextButton>(find.byKey(const Key('draw-clear'))).onPressed, isNull);
    final pad = tester.getTopLeft(find.byKey(const Key('draw-pad')));
    await tester.dragFrom(pad + const Offset(40, 40), const Offset(120, 60));
    await tester.pump();
    expect(tester.widget<TextButton>(find.byKey(const Key('draw-clear'))).onPressed, isNotNull);
    await tester.tap(find.byKey(const Key('draw-undo')));
    await tester.pump();
    expect(tester.widget<TextButton>(find.byKey(const Key('draw-clear'))).onPressed, isNull);
  });

  testWidgets('Character Quest shows the person and episode, and the journal at the end', (tester) async {
    final container = await _open(tester, 'character-quest');
    expect(find.textContaining('Ruth, episode 1'), findsOneWidget);
    final controller = container.read(localRoundControllerProvider.notifier);
    for (var index = 0; index < 4; index++) {
      controller.select(_state(container).current!.answer);
      await tester.tap(find.byKey(const Key('local-submit')));
      await tester.pump();
      expect(find.byKey(const Key('journal-entry')), findsOneWidget);
      await tester.tap(find.byKey(const Key('local-continue')));
      await tester.pump();
    }
    expect(find.text('Journal'), findsOneWidget);
  });

  testWidgets('a relay hands the phone to the next teammate at each stage', (tester) async {
    final container = await _open(tester, 'team-relay');
    await tester.tap(find.byKey(const Key('teams-2')));
    await tester.pump();
    final controller = container.read(localRoundControllerProvider.notifier);
    for (var stage = 1; stage <= 3; stage++) {
      expect(find.text('Team 1: your turn'), findsOneWidget);
      expect(find.textContaining('Teammate $stage: take the phone'), findsOneWidget);
      controller.select(_state(container).current!.answer);
      await tester.tap(find.byKey(const Key('local-submit')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('local-continue')));
      await tester.pumpAndSettle();
    }
    expect(find.text('Team 2: your turn'), findsOneWidget);
    expect(find.textContaining('Teammate 1: take the phone'), findsOneWidget);
    expect(find.byKey(const Key('team-score-0')), findsOneWidget);
    expect(find.text('Team 1 · 3'), findsOneWidget);
  });
}
