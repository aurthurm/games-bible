import 'dart:io';

import 'package:bible_games/features/gameplay/application/play_session.dart';
import 'package:bible_games/features/gameplay/domain/daily_five.dart';
import 'package:bible_games/features/gameplay/domain/find_the_evidence.dart';
import 'package:bible_games/features/gameplay/domain/finish_the_verse.dart';
import 'package:bible_games/features/gameplay/domain/verse_scramble.dart';
import 'package:bible_games/features/gameplay/domain/who_am_i.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final finish = FinishTheVersePack.fromJsonString(
    File('assets/packs/finish_the_verse_v1.json').readAsStringSync(),
  );
  final who = WhoAmIPack.fromJsonString(
    File('assets/packs/who_am_i_v1.json').readAsStringSync(),
  );
  final scramble = VerseScramblePack.fromJsonString(
    File('assets/packs/verse_scramble_v1.json').readAsStringSync(),
  );
  final evidence = FindTheEvidencePack.fromJsonString(
    File('assets/packs/find_the_evidence_v1.json').readAsStringSync(),
  );

  DailyTrail trailFor(String date) {
    return buildDailyTrail(date: date, finish: finish, who: who, scramble: scramble, evidence: evidence);
  }

  test('one date always deals the same five released modes', () {
    const date = '2026-11-22';
    final first = trailFor(date);
    final second = trailFor(date);
    expect(second.seed, first.seed);
    expect(first.steps.map((step) => step.kind), [
      DailyKind.finish,
      DailyKind.who,
      DailyKind.scramble,
      DailyKind.evidence,
      DailyKind.who,
    ]);
    expect(second.steps.map((step) => step.itemId), first.steps.map((step) => step.itemId));
    expect(first.steps[1].itemId, isNot(first.steps[4].itemId));
    expect(first.completed, isFalse);
    for (final step in first.steps) {
      final withdrawn = switch (step.kind) {
        DailyKind.finish => finish.tryById(step.itemId)!.withdrawn,
        DailyKind.who => who.tryById(step.itemId)!.withdrawn,
        DailyKind.scramble => scramble.tryById(step.itemId)!.withdrawn,
        DailyKind.evidence => evidence.tryById(step.itemId)!.withdrawn,
      };
      expect(withdrawn, isFalse);
    }
  });

  test('a different day can deal different items and does not sell the missed day', () {
    final today = trailFor('2026-11-22');
    final other = trailFor('2026-01-01');
    expect(other.seed, isNot(today.seed));
    expect(other.date, isNot(today.date));
    expect(other.steps.map((step) => step.kind), today.steps.map((step) => step.kind));
  });

  test('finishing the trail records XP once', () {
    var trail = trailFor('2026-11-22');
    for (var step = 0; step < 5; step++) {
      expect(trail.completed, isFalse);
      trail = recordDailyStep(trail, correct: true, xpGranted: 100);
    }
    expect(trail.completed, isTrue);
    expect(trail.xp, 500);
    final again = recordDailyStep(trail, correct: true, xpGranted: 100);
    expect(again.xp, 500);
    expect(again.completed, isTrue);
  });

  test('a playlist step does not consume the free-play seed or its checkpoint', () async {
    final store = MemoryProgressStore();
    final session = PlaySession(pack: finish, store: store);
    final question = trailFor('2026-11-22').steps.first;
    session.beginPlaylist(finish.tryById(question.itemId)!, seed: 7);
    session.selectOption(0, session.state.current!.blanks.single.answer);
    await session.submit();
    expect(session.state.pending!.xpGranted, 100);
    expect(await store.loadCheckpoint(), isNull);
    expect(await store.takeNextSeed(), 1);
    expect(await store.totalXp(), 100);
  });
}
