import 'dart:io';

import 'package:bible_games/features/gameplay/application/local_round_session.dart';
import 'package:bible_games/features/gameplay/domain/adaptive_duel.dart';
import 'package:bible_games/features/gameplay/domain/conversation.dart';
import 'package:bible_games/features/gameplay/domain/local_round.dart';
import 'package:bible_games/features/gameplay/domain/party.dart';
import 'package:bible_games/features/gameplay/domain/scene.dart';
import 'package:bible_games/features/gameplay/domain/word_search.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';

LocalRoundPack _load() {
  LocalRoundPack read(String name) => LocalRoundPack.fromJsonString(File('assets/packs/$name').readAsStringSync());
  return read('remaining_p1_v1.json').merge(read('local_p2_v1.json')).merge(read('draft_scenes_v1.json')).merge(read('remaining_modes_v1.json'));
}

void main() {
  final pack = _load();

  LocalRoundSession fresh([MemoryProgressStore? store]) => LocalRoundSession(pack: pack, store: store ?? MemoryProgressStore());

  test('no mode is hidden and each has at least ten items across the three levels', () {
    for (final game in pack.games) {
      expect(game.hidden, isFalse, reason: game.id);
    }
    for (final id in [
      'word-search', 'yes-no-unknown', 'reviewed-riddle', 'witness-interview', 'explain-it-simply', 'teach-the-scholar', 'bible-analogy',
      'adaptive-duel', 'team-relay', 'bible-detective', 'escape-the-bible-room', 'journey-through-the-bible', 'character-quest',
      'artifact-adventure', 'retell-the-story', 'bible-taboo', 'charades', 'draw-and-guess',
    ]) {
      final game = pack.tryGame(id)!;
      expect(game.active.length, greaterThanOrEqualTo(10), reason: id);
      expect({for (final item in game.active) item.difficulty}, {1, 2, 3}, reason: id);
      expect(game.mechanic, isNotEmpty, reason: id);
    }
  });

  group('word search', () {
    test('a drag in either direction, a tap on the first and last letter, and the word list each find a word', () async {
      final session = fresh();
      await session.start('word-search');
      expect(session.state.items.length, 3);
      final grid = gridOfItem(session.state.current!, session.state.seed);
      final words = session.state.current!.answer.split('|');
      expect(grid.placements.map((placement) => placement.word), words);

      final first = grid.placements[0].cells;
      session.selectLine(first.first.$1, first.first.$2, first.last.$1, first.last.$2);
      expect(session.state.typed.split(','), [words[0]]);

      final second = grid.placements[1].cells;
      session.selectLine(second.last.$1, second.last.$2, second.first.$1, second.first.$2);
      expect(session.state.typed.split(','), containsAll([words[0], words[1]]));

      final third = grid.placements[2].cells;
      session.tapCell(third.first.$1, third.first.$2);
      expect(session.state.path, ['${third.first.$1},${third.first.$2}']);
      session.tapCell(third.last.$1, third.last.$2);
      expect(session.state.path, isEmpty);
      expect(session.state.typed.split(','), contains(words[2]));

      session.markWord('${words[3].toLowerCase()}!');
      expect(session.state.typed.split(','), contains(words[3]));
    });

    test('a bad line or a word that is not listed is refused with a reason', () async {
      final session = fresh();
      await session.start('word-search');
      final grid = gridOfItem(session.state.current!, session.state.seed);
      session.selectLine(0, 0, 1, 2);
      expect(session.state.notice, 'Those letters are not in a straight line.');
      final cells = grid.placements.first.cells;
      session.selectLine(cells.first.$1, cells.first.$2, cells[1].$1, cells[1].$2);
      expect(session.state.notice, 'That is not a word on the list.');
      expect(session.state.typed, isEmpty);
      session.markWord('ZZZZ');
      expect(session.state.notice, 'That is not a word on the list.');
      session.markWord(grid.placements.first.word);
      session.markWord(grid.placements.first.word);
      expect(session.state.notice, contains('already found'));
      session.tapCell(2, 2);
      session.tapCell(2, 2);
      expect(session.state.path, isEmpty);
    });

    test('every word found scores 100, some missing scores nothing, and the found words survive a pause', () async {
      final store = MemoryProgressStore();
      final partial = fresh(store);
      await partial.start('word-search');
      final grid = gridOfItem(partial.state.current!, partial.state.seed);
      final cells = grid.placements.first.cells;
      partial.selectLine(cells.first.$1, cells.first.$2, cells.last.$1, cells.last.$2);
      await partial.pause();
      final resumed = fresh(store);
      expect(await resumed.resume('word-search'), isTrue);
      expect(resumed.state.typed, grid.placements.first.word);
      expect(gridOfItem(resumed.state.current!, resumed.state.seed).rows, grid.rows);
      await resumed.submit();
      expect(resumed.state.pending!.correct, isFalse);
      expect(resumed.state.pending!.xpGranted, 0);

      final full = fresh(store);
      await full.start('word-search');
      final board = gridOfItem(full.state.current!, full.state.seed);
      for (final placement in board.placements) {
        full.markWord(placement.word);
      }
      await full.submit();
      expect(full.state.pending!.correct, isTrue);
      expect(full.state.pending!.xpGranted, 100);
    });

    test('nothing found yet asks for a word before it checks', () async {
      final session = fresh();
      await session.start('word-search');
      await session.submit();
      expect(session.state.pending, isNull);
      expect(session.state.notice, 'Find at least one word first.');
    });
  });

  group('questions and hints', () {
    test('Ask Twenty Questions answers from the menu, stops at the limit, and keeps what was asked', () async {
      final store = MemoryProgressStore();
      final session = fresh(store);
      await session.start('yes-no-unknown');
      final item = session.state.current!;
      final plan = askPlanOf(item)!;
      expect(plan.questions.length, greaterThanOrEqualTo(10));
      expect({for (final question in plan.questions) question.answer}, {'yes', 'no', 'unknown'});
      for (final question in plan.questions.take(plan.limit)) {
        session.askQuestion(question.id);
      }
      expect(session.state.mech.asked.length, plan.limit);
      session.askQuestion(plan.questions[plan.limit].id);
      expect(session.state.mech.asked.length, plan.limit);
      expect(session.state.notice, 'No questions left. Make your choice.');
      session.askQuestion(plan.questions.first.id);
      expect(session.state.mech.asked.length, plan.limit);
      await session.pause();
      final resumed = fresh(store);
      await resumed.resume('yes-no-unknown');
      expect(resumed.state.mech.asked.length, plan.limit);

      resumed.select(item.options.firstWhere((option) => option != item.answer));
      await resumed.submit();
      expect(resumed.state.pending!.correct, isFalse);
      expect(resumed.state.pending!.xpGranted, 0);
    });

    test('naming the hidden answer scores 100', () async {
      final session = fresh();
      await session.start('yes-no-unknown');
      session.askQuestion(askPlanOf(session.state.current!)!.questions.first.id);
      session.select(session.state.current!.answer);
      await session.submit();
      expect(session.state.pending!.correct, isTrue);
      expect(session.state.pending!.xpGranted, 100);
    });

    test('the witness only repeats verse lines, and answers only while questions remain', () async {
      final session = fresh();
      await session.start('witness-interview');
      final item = session.state.current!;
      final plan = interviewPlanOf(item)!;
      expect(plan.intro.toLowerCase(), contains('fictional'));
      final verses = item.evidence.map((node) => node.text).join(' ');
      for (final question in plan.questions) {
        expect(verses, contains(question.reply), reason: question.id);
      }
      for (final question in plan.questions.take(plan.limit + 1)) {
        session.askQuestion(question.id);
      }
      expect(session.state.mech.asked.length, plan.limit);
    });

    test('a riddle gives its hints one at a time', () async {
      final session = fresh();
      await session.start('reviewed-riddle');
      final hints = hintsOf(session.state.current!);
      expect(hints.length, 3);
      for (var shown = 1; shown <= 3; shown++) {
        session.revealHint();
        expect(session.state.mech.hints, shown);
      }
      session.revealHint();
      expect(session.state.mech.hints, 3);
      session.select(session.state.current!.answer);
      await session.submit();
      expect(session.state.pending!.correct, isTrue);
    });

    test('Explain It Simply shows the passage before the answer', () async {
      final item = pack.tryGame('explain-it-simply')!.active.first;
      expect(item.raw['showPassage'], isTrue);
      expect(item.reflect, isTrue);
    });
  });

  group('scenes', () {
    test('the final question stays locked until the needed clues are open', () async {
      final session = fresh();
      await session.start('bible-detective');
      final item = session.state.current!;
      final scene = sceneOf(item)!;
      expect(scene.need, isNotEmpty);
      session.select(item.answer);
      await session.submit();
      expect(session.state.pending, isNull);
      expect(session.state.notice, startsWith('Open'));
      for (final id in scene.need) {
        session.inspect(id);
      }
      expect(scene.unlocked(session.state.mech.inspected), isTrue);
      await session.submit();
      expect(session.state.pending!.correct, isTrue);
    });

    test('a locked hotspot opens only with the prop another hotspot gives', () async {
      final game = pack.tryGame('escape-the-bible-room')!;
      final session = fresh();
      await session.start('escape-the-bible-room');
      final item = session.state.current!;
      final scene = sceneOf(item)!;
      final locked = scene.hotspots.firstWhere((spot) => spot.requires != null);
      session.inspect(locked.id);
      expect(session.state.mech.inspected, isNot(contains(locked.id)));
      expect(session.state.notice, locked.lockedText.isEmpty ? 'It is locked.' : locked.lockedText);
      final giver = scene.hotspots.firstWhere((spot) => spot.gives == locked.requires);
      session.inspect(giver.id);
      expect(session.state.mech.held, contains(locked.requires));
      expect(session.state.notice, startsWith('You pick up'));
      session.inspect(locked.id);
      expect(session.state.mech.inspected, contains(locked.id));
      for (final spot in game.active.expand((entry) => sceneOf(entry)!.hotspots)) {
        expect(spot.x, inInclusiveRange(0, 1));
        expect(spot.y, inInclusiveRange(0, 1));
      }
    });

    test('every escape room can be solved from an empty inventory', () {
      for (final item in pack.tryGame('escape-the-bible-room')!.active) {
        final scene = sceneOf(item)!;
        final held = <String>{};
        final opened = <String>{};
        var moved = true;
        while (moved) {
          moved = false;
          for (final spot in scene.hotspots) {
            if (opened.contains(spot.id) || !hotspotOpens(spot, held)) continue;
            opened.add(spot.id);
            if (spot.gives != null) held.add(spot.gives!);
            moved = true;
          }
        }
        expect(scene.need.every(opened.contains), isTrue, reason: item.id);
      }
    });

    test('a journey route is dealt whole and the stops can be read on the picture', () async {
      final session = fresh();
      await session.start('journey-through-the-bible');
      final item = session.state.current!;
      expect(session.state.items.length, 1);
      expect(item.options.length, inInclusiveRange(4, 5));
      for (final step in item.options) {
        session.toggleOrder(step);
      }
      await session.submit();
      expect(session.state.pending!.correct, isTrue);
    });

    test('Character Quest deals one person at a time, in episode order', () async {
      final people = <String>[];
      for (var seed = 1; seed <= 3; seed++) {
        final store = MemoryProgressStore()..namedSeeds['character-quest'] = seed;
        final session = fresh(store);
        await session.start('character-quest');
        final episodes = session.state.items;
        expect(episodes.map((item) => item.raw['episode']), [1, 2, 3, 4]);
        expect(episodes.map((item) => item.raw['character']).toSet().length, 1);
        expect(episodes.every((item) => item.raw['journal'] is String), isTrue);
        people.add(episodes.first.raw['character'] as String);
      }
      expect(people.toSet().length, 3);
      expect(people, contains('Ruth'));
    });

    test('an artifact is connected to its passage and its journal entry is unlocked', () async {
      final session = fresh();
      await session.start('artifact-adventure');
      final item = session.state.current!;
      expect(item.raw['journal'], isA<String>());
      expect(item.raw['caveat'], contains('not an archaeological artefact'));
      for (final id in sceneOf(item)?.need ?? const <String>[]) {
        session.inspect(id);
      }
      session.select(item.answer);
      await session.submit();
      expect(session.state.pending!.correct, isTrue);
    });
  });

  group('adaptive duel', () {
    test('the first duel is Medium, and its result sets the level of the next', () async {
      final store = MemoryProgressStore();
      final first = fresh(store);
      await first.start('adaptive-duel');
      expect(first.state.duel!.level, 2);
      expect(first.state.items.length, duelRoundSize);
      expect(first.state.duel!.bot.length, duelRoundSize);
      for (var index = 0; index < duelRoundSize; index++) {
        first.select(first.state.current!.answer);
        await first.submit();
        await first.continueRound();
      }
      expect(first.state.phase, LocalPhase.complete);
      final expected = nextDuelLevel(level: 2, player: duelRoundSize, bot: first.state.duel!.botScore(duelRoundSize));
      final second = fresh(store);
      await second.start('adaptive-duel');
      expect(second.state.duel!.level, expected);
      expect(second.state.items.every((item) => (item.difficulty - expected).abs() <= 1), isTrue);
    });

    test('losing every question moves the next duel down unless the bot also missed them all', () async {
      final store = MemoryProgressStore();
      final first = fresh(store);
      await first.start('adaptive-duel');
      for (var index = 0; index < duelRoundSize; index++) {
        final item = first.state.current!;
        first.select(item.options.firstWhere((option) => option != item.answer));
        await first.submit();
        await first.continueRound();
      }
      final bot = first.state.duel!.botScore(duelRoundSize);
      final second = fresh(store);
      await second.start('adaptive-duel');
      expect(second.state.duel!.level, nextDuelLevel(level: 2, player: 0, bot: bot));
      if (bot > 0) expect(second.state.duel!.level, 1);
    });

    test('a saved duel replays the same bot', () async {
      final store = MemoryProgressStore();
      final session = fresh(store);
      await session.start('adaptive-duel');
      final bot = session.state.duel!.bot;
      await session.pause();
      final resumed = fresh(store);
      await resumed.resume('adaptive-duel');
      expect(resumed.state.duel!.bot, bot);
      expect(resumed.state.items.map((item) => item.id), session.state.items.map((item) => item.id));
    });
  });

  group('party games', () {
    test('a party round waits for the number of teams, then teams take turns and keep score', () async {
      final store = MemoryProgressStore();
      final session = fresh(store);
      await session.start('bible-taboo');
      expect(session.state.teams!.ready, isFalse);
      await session.setTeams(7);
      expect(session.state.teams!.ready, isFalse);
      await session.setTeams(2);
      expect(session.state.teams!.scores, [0, 0]);

      session.revealPrompt();
      session.select('got-it');
      await session.submit();
      expect(session.state.teams!.scores, [1, 0]);
      expect(session.state.pending!.xpGranted, 100);
      await session.continueRound();

      session.revealPrompt();
      session.select('got-it');
      await session.submit();
      expect(session.state.teams!.scores, [1, 1]);
      await session.continueRound();

      session.revealPrompt();
      session.select('skip');
      await session.submit();
      expect(session.state.teams!.scores, [1, 1]);
    });

    test('a turn that runs out of time is skipped and scores nothing', () async {
      final session = fresh();
      await session.start('charades');
      await session.setTeams(3);
      session.revealPrompt();
      await session.timeUp();
      expect(session.state.pending!.correct, isFalse);
      expect(session.state.pending!.xpGranted, 0);
      expect(session.state.teams!.scores, [0, 0, 0]);
    });

    test('team scores survive a pause', () async {
      final store = MemoryProgressStore();
      final session = fresh(store);
      await session.start('draw-and-guess');
      await session.setTeams(2);
      session.revealPrompt();
      session.select('got-it');
      await session.submit();
      await session.pause();
      final resumed = fresh(store);
      await resumed.resume('draw-and-guess');
      expect(resumed.state.teams!.scores, [1, 0]);
    });

    test('a relay gives each team its own chain of three stages', () async {
      final session = fresh();
      await session.start('team-relay');
      await session.setTeams(2);
      expect(session.state.items.length, 6);
      expect(session.state.items.map((item) => item.raw['stage']), [1, 2, 3, 1, 2, 3]);
      expect(session.state.items[0].raw['chain'], isNot(session.state.items[3].raw['chain']));
      for (var index = 0; index < 6; index++) {
        final item = session.state.current!;
        session.select(index < 3 ? item.answer : item.options.firstWhere((option) => option != item.answer));
        await session.submit();
        await session.continueRound();
      }
      expect(session.state.teams!.scores, [3, 0]);
      expect(leadingTeams(session.state.teams!.scores), [0]);
    });
  });
}
