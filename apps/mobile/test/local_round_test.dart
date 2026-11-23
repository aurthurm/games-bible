import 'dart:io';

import 'package:bible_games/features/gameplay/application/local_round_session.dart';
import 'package:bible_games/features/gameplay/domain/local_round.dart';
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
    final item = timeline.state.current!;
    for (final step in item.options) {
      timeline.toggleOrder(step);
    }
    await timeline.submit();
    expect(timeline.state.pending!.correct, isTrue);
    expect(await store.totalXp(), 100);

    await timeline.start('build-the-timeline');
    for (final step in timeline.state.current!.options.reversed) {
      timeline.toggleOrder(step);
    }
    await timeline.submit();
    expect(timeline.state.pending!.correct, isFalse);

    final guess = LocalRoundSession(pack: pack, store: store);
    await guess.start('word-guess');
    guess.type('WANT');
    await guess.submit();
    expect(guess.state.pending!.xpGranted, 100);

    final grid = LocalRoundSession(pack: pack, store: store);
    await grid.start('word-search');
    grid.tapCell(0, 0);
    grid.tapCell(0, 1);
    grid.tapCell(0, 2);
    grid.tapCell(0, 3);
    await grid.submit();
    expect(grid.state.pending!.correct, isTrue);
    expect(await store.totalXp(), 300);
  });

  test('a hidden name ignores the space and a reference asks for the chapter', () async {
    final hidden = pack.tryGame('hidden-bible-names')!;
    expect(hidden.items.single.prompt.contains('not scripture'), isTrue);
    expect(
      localAnswerMatches(hidden.kind, hidden.items.single, typed: 'jonah'),
      isTrue,
    );
    final reference = pack.tryGame('verse-reference')!;
    expect(reference.items.single.answer, 'Psalm 23');
    expect(reference.items.single.prompt.contains('Psalm'), isFalse);
    expect(reference.items.single.options, contains('Psalm 23'));

    final store = MemoryProgressStore();
    final jigsaw = LocalRoundSession(pack: pack, store: store);
    await jigsaw.start('passage-jigsaw');
    for (final step in jigsaw.state.current!.options) {
      jigsaw.toggleOrder(step);
    }
    await jigsaw.submit();
    expect(jigsaw.state.pending!.correct, isTrue);
  });

  test('charades can be skipped without a camera', () async {
    final store = MemoryProgressStore();
    final session = LocalRoundSession(pack: pack, store: store);
    await session.start('charades');
    session.revealPrompt();
    expect(session.state.revealed, isTrue);
    session.select('skip');
    await session.submit();
    expect(session.state.pending!.correct, isFalse);
    expect(session.state.pending!.xpGranted, 0);
  });

  test('a correct practice duel opens the next level on the next visit', () async {
    final store = MemoryProgressStore();
    final first = LocalRoundSession(pack: pack, store: store);
    await first.start('adaptive-duel');
    expect(first.state.current!.id, 'duel-practice');
    expect(first.state.current!.prompt, contains('no other player'));
    first.select('the heaven and the earth');
    await first.submit();
    await first.continueRound();
    expect(first.state.phase, LocalPhase.complete);

    final second = LocalRoundSession(pack: pack, store: store);
    await second.start('adaptive-duel');
    expect(second.state.current!.id, 'duel-next');
    second.select('the heaven and the earth');
    await second.submit();
    await second.continueRound();

    final third = LocalRoundSession(pack: pack, store: store);
    await third.start('adaptive-duel');
    expect(third.state.current!.id, 'duel-practice');
  });

  test('the relay is three questions on one phone', () async {
    final relay = pack.tryGame('team-relay')!;
    expect(relay.roundSize, 3);
    expect(relay.items.every((item) => item.prompt.contains('No live room')), isTrue);
    final store = MemoryProgressStore();
    final session = LocalRoundSession(pack: pack, store: store);
    await session.start('team-relay');
    expect(session.state.items.map((item) => item.id).toSet(), {'relay-sold', 'relay-wept', 'relay-created'});
  });

  test('draft scenes show an unreviewed picture and score the verse', () async {
    final detective = pack.tryGame('bible-detective')!;
    expect(detective.items.every((item) => item.image.endsWith('acts-12-courtyard.png')), isTrue);
    expect(detective.items.first.caption, contains('Unreviewed draft'));
    expect(detective.items.first.caption, contains('Fictional'));
    final lamp = detective.items.firstWhere((item) => item.id == 'detective-lamp');
    expect(lamp.answer, 'Not stated');
    expect(lamp.evidence.single.text.toLowerCase().contains('lamp'), isFalse);

    final session = LocalRoundSession(pack: pack, store: MemoryProgressStore());
    await session.start('bible-detective');
    while (session.state.phase == LocalPhase.playing && session.state.current != null) {
      final item = session.state.current!;
      session.select(item.id == 'detective-lamp' ? 'Not stated' : 'His chains fell off from his hands.');
      await session.submit();
      expect(session.state.pending!.correct, isTrue);
      if (item.id == 'detective-chains') expect(session.state.pending!.xpGranted, 100);
      await session.continueRound();
    }
    expect(session.state.phase, LocalPhase.complete);

    final journey = LocalRoundSession(pack: pack, store: MemoryProgressStore());
    await journey.start('journey-through-the-bible');
    expect(journey.state.current!.caption, contains('not a map'));
    for (final step in journey.state.current!.options) {
      journey.toggleOrder(step);
    }
    await journey.submit();
    expect(journey.state.pending!.correct, isTrue);

    final sling = pack.tryGame('artifact-adventure')!.items.single;
    expect(sling.image, endsWith('sling.png'));
    expect(sling.caption, contains('not an archaeological artefact'));
    expect(sling.prompt.contains('1 Samuel 17:40'), isFalse);
  });

  test('own words are not the verse score', () async {
    final explain = pack.tryGame('explain-it-simply')!;
    expect(explain.items.single.reflect, isTrue);
    final session = LocalRoundSession(pack: pack, store: MemoryProgressStore());
    await session.start('explain-it-simply');
    session.type('This is my own sentence and it is not the verse.');
    session.select('Jonah preached from the ship.');
    await session.submit();
    expect(session.state.pending!.correct, isFalse);
    expect(session.state.pending!.xpGranted, 0);
    final analogy = pack.tryGame('bible-analogy')!;
    expect(analogy.items.single.prompt, contains('made up'));
    expect(analogy.items.single.reflect, isTrue);
  });
}
