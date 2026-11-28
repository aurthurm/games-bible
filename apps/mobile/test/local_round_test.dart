import 'dart:io';

import 'package:bible_games/features/gameplay/application/local_round_session.dart';
import 'package:bible_games/features/gameplay/domain/local_round.dart';
import 'package:bible_games/features/gameplay/domain/word_search.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final pack = LocalRoundPack.fromJsonString(
    File('assets/packs/remaining_p1_v1.json').readAsStringSync(),
  ).merge(LocalRoundPack.fromJsonString(File('assets/packs/local_p2_v1.json').readAsStringSync())).merge(
    LocalRoundPack.fromJsonString(File('assets/packs/draft_scenes_v1.json').readAsStringSync()),
  ).merge(LocalRoundPack.fromJsonString(File('assets/packs/remaining_modes_v1.json').readAsStringSync()));

  test('blocked modes are named and not playable', () {
    expect(pack.independentReview, isFalse);
    expect(pack.blocked.map((entry) => entry['id']), [
      'challenge-a-friend',
      'live-quiz',
      'family-mixed',
    ]);
    expect(pack.games.map((game) => game.id), localGameIds);
    expect(pack.tryGame('challenge-a-friend'), isNull);
    // There is no padding. Every mode is offered and has at least six genuine items.
    for (final game in pack.games) {
      expect(game.hidden, isFalse, reason: game.id);
      expect(game.active.length, greaterThanOrEqualTo(6), reason: game.id);
      expect(game.items.every((item) => !item.id.contains('plus-')), isTrue, reason: game.id);
      expect(game.items.every((item) => item.difficulty >= 1 && item.difficulty <= 3), isTrue, reason: game.id);
    }
  });

  test('a disputable claim is not dealt and not stated means the verse is silent', () {
    final game = pack.tryGame('true-false')!;
    final round = localSessionForSeed(game, 1);
    expect(round.map((item) => item.id), isNot(contains('tf-shepherd-dispute')));
    final sun = game.items.firstWhere((item) => item.id == 'tf-sun');
    expect(sun.answer, 'Not stated');
    expect(sun.evidence.single.text.contains('sun'), isFalse);
  });

  test('timeline order, a typed word, and a found grid word score once', () async {
    final store = MemoryProgressStore();
    final timeline = LocalRoundSession(pack: pack, store: store);
    await timeline.start('build-the-timeline');
    timeline.openQuestion(0);
    final item = timeline.state.current!;
    for (final step in item.options) {
      timeline.toggleOrder(step);
    }
    await timeline.saveAnswer();
    await timeline.review();
    expect(timeline.state.marks.first.correct, isTrue);
    expect(await store.totalXp(), 100);

    final again = LocalRoundSession(pack: pack, store: store);
    await again.start('build-the-timeline');
    again.openQuestion(0);
    for (final step in again.state.current!.options.reversed) {
      again.toggleOrder(step);
    }
    await again.saveAnswer();
    await again.review();
    expect(again.state.marks.first.correct, isFalse);

    final guess = LocalRoundSession(pack: pack, store: store);
    await guess.start('word-guess');
    guess.openQuestion(0);
    guess.type(guess.state.current!.answer);
    await guess.saveAnswer();
    await guess.review();
    expect(guess.state.marks.first.correct, isTrue);
    expect(await store.totalXp(), 200);

    final grid = LocalRoundSession(pack: pack, store: store);
    await grid.start('word-search');
    final board = gridOfItem(grid.state.current!, grid.state.seed);
    for (final placement in board.placements) {
      final cells = placement.cells;
      grid.selectLine(cells.first.$1, cells.first.$2, cells.last.$1, cells.last.$2);
    }
    await grid.submit();
    expect(grid.state.pending!.correct, isTrue);
    expect(await store.totalXp(), 300);
  });

  test('a hidden name ignores the space and a reference asks for the chapter', () async {
    final hidden = pack.tryGame('hidden-bible-names')!;
    final jonah = hidden.items.firstWhere((item) => item.id == 'hidden-jonah');
    expect(hidden.items.every((item) => item.prompt.contains('not scripture')), isTrue);
    expect(localAnswerMatches(hidden.kind, jonah, typed: 'jonah'), isTrue);
    final reference = pack.tryGame('verse-reference')!;
    final psalm = reference.items.firstWhere((item) => item.id == 'ref-psalm-23');
    expect(psalm.answer, 'Psalm 23');
    expect(psalm.prompt.contains('Psalm'), isFalse);
    expect(psalm.options, contains('Psalm 23'));

    final store = MemoryProgressStore();
    final jigsaw = LocalRoundSession(pack: pack, store: store);
    await jigsaw.start('passage-jigsaw');
    jigsaw.openQuestion(0);
    for (final step in jigsaw.state.current!.options) {
      jigsaw.toggleOrder(step);
    }
    await jigsaw.saveAnswer();
    await jigsaw.review();
    expect(jigsaw.state.marks.first.correct, isTrue);
  });

  test('a saved set can be reviewed without checking each question first', () async {
    final store = MemoryProgressStore();
    final session = LocalRoundSession(pack: pack, store: store);
    await session.start('bible-detective');
    for (var index = 0; index < session.state.items.length; index++) {
      session.openQuestion(index);
      session.select(session.state.current!.answer);
      await session.saveAnswer();
    }
    expect(session.state.pending, isNull);
    await session.review();
    expect(session.state.reviewed, isTrue);
    expect(session.state.marks.every((mark) => mark.correct), isTrue);
  });

  test('own words are not the verse score', () async {
    final explain = pack.tryGame('explain-it-simply')!;
    expect(explain.items.every((item) => item.reflect), isTrue);
    final session = LocalRoundSession(pack: pack, store: MemoryProgressStore());
    await session.start('explain-it-simply');
    session.openQuestion(0);
    session.type('This is my own sentence and it is not the verse.');
    session.select(session.state.current!.options.firstWhere((option) => option != session.state.current!.answer));
    await session.saveAnswer();
    await session.review();
    expect(session.state.marks.first.correct, isFalse);
    expect(session.state.marks.first.xpGranted, 0);
    final analogy = pack.tryGame('bible-analogy')!;
    expect(analogy.items.every((item) => item.prompt.contains('made up')), isTrue);
    expect(analogy.items.every((item) => item.reflect), isTrue);
  });
}
