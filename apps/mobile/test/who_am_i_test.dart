import 'dart:io';

import 'package:bible_games/features/gameplay/application/who_am_i_session.dart';
import 'package:bible_games/features/gameplay/domain/who_am_i.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final pack = WhoAmIPack.fromJsonString(
    File('assets/packs/who_am_i_v1.json').readAsStringSync(),
  );

  test('the pack is local practice without portraits', () {
    expect(pack.practiceOnly, isTrue);
    expect(pack.independentReview, isFalse);
    expect(pack.portraits, isFalse);
    expect(pack.rightsStatus, 'unresolved-not-for-public-distribution');
    expect(pack.xpByCluesRevealed, whoAmIXpByCluesRevealed);
    expect(pack.items.where((item) => item.withdrawn), isNotEmpty);
    expect(pack.items.where((item) => !item.withdrawn).every((item) => item.book != null), isTrue);
  });

  test('the same seed deals the same people and skips withdrawn identities', () {
    final first = whoSessionForSeed(pack, 1).map((item) => item.id).toList();
    expect(whoSessionForSeed(pack, 1).map((item) => item.id).toList(), first);
    expect(first, hasLength(3));
    expect(first, isNot(contains('who-jonah-withdrawn')));
    for (var seed = 0; seed < 8; seed++) {
      expect(whoSessionForSeed(pack, seed).any((item) => item.withdrawn), isFalse);
    }
  });

  test('an earlier clue is worth more, and a miss is zero', () {
    expect(xpForWhoAmI(correct: true, cluesRevealed: 1), 100);
    expect(xpForWhoAmI(correct: true, cluesRevealed: 2), 80);
    expect(xpForWhoAmI(correct: true, cluesRevealed: 5), 20);
    expect(xpForWhoAmI(correct: false, cluesRevealed: 5), 0);
    expect(
      () => xpForWhoAmI(correct: true, cluesRevealed: 0),
      throwsArgumentError,
    );
  });

  test('aliases match and same-name or rejected names do not', () {
    final joseph = pack.tryById('who-joseph-son-of-jacob')!;
    expect(nameMatches(joseph, 'Joseph'), isTrue);
    expect(nameMatches(joseph, ' joseph son of jacob '), isTrue);
    expect(nameMatches(joseph, 'Joseph of Arimathea'), isFalse);
    expect(nameMatches(joseph, 'Joseph the husband of Mary'), isFalse);

    final mary = pack.tryById('who-mary-mother-of-jesus')!;
    expect(nameMatches(mary, 'Mary the mother of Jesus'), isTrue);
    expect(nameMatches(mary, 'Mary'), isFalse);
    expect(nameMatches(mary, 'Mary Magdalene'), isFalse);

    final paul = pack.tryById('who-paul')!;
    expect(nameMatches(paul, 'Paul'), isTrue);
    expect(nameMatches(paul, 'Saul'), isTrue);
    expect(nameMatches(paul, 'Saul of Tarsus'), isTrue);
    expect(nameMatches(paul, 'Gamaliel'), isFalse);
  });

  test('clues do not contain the identity or an alias', () {
    for (final question in pack.items) {
      for (final clue in question.clues) {
        for (final name in question.acceptedNames) {
          expect(
            RegExp('\\b${RegExp.escape(name)}\\b', caseSensitive: false).hasMatch(clue.text),
            isFalse,
            reason: '${question.id} leaks $name',
          );
        }
        expect(clue.evidence.trim(), isNotEmpty);
      }
    }
  });

  test('three wrong names end the person, and a blank guess does not count', () async {
    final store = MemoryProgressStore();
    final session = WhoAmISession(pack: pack, store: store);
    await session.startNew();
    final person = session.state.current!;
    await session.submit();
    expect(session.state.guessesLeft, whoAmIMaxGuesses);
    expect(session.state.pending, isNull);

    for (var attempt = 0; attempt < 2; attempt++) {
      session.setDraft('not a person');
      await session.submit();
      expect(session.state.pending, isNull);
    }
    expect(session.state.guessesLeft, 1);
    session.setDraft('still wrong');
    await session.submit();
    expect(session.state.pending!.correct, isFalse);
    expect(session.state.pending!.xpGranted, 0);
    expect(session.state.current!.id, person.id);
    expect(await store.totalXp(), 0);
    final attempts = await store.attempts();
    expect(attempts, hasLength(1));
    expect(attempts.single.questionId, person.id);
    expect(attempts.single.gameId, whoAmIGameId);
    expect(attempts.single.correct, isFalse);
    expect(attempts.single.hintUsed, isFalse);
    expect(await store.cleanRecallCount(), 0);
  });

  test('the next clue lowers the score, and a later success is not blocked by a miss', () async {
    final store = MemoryProgressStore();
    final session = WhoAmISession(pack: pack, store: store);
    await session.startNew();
    final personId = session.state.current!.id;
    await session.nextClue();
    session.setDraft(session.state.current!.identity);
    await session.submit();
    expect(session.state.pending!.xpGranted, 80);

    store.namedSeeds[whoAmIGameId] = 1;
    final again = WhoAmISession(pack: pack, store: store);
    await again.startNew();
    expect(again.state.current!.id, personId);
    again.setDraft(again.state.current!.identity);
    await again.submit();
    expect(again.state.pending!.duplicate, isTrue);
    expect(again.state.pending!.xpGranted, 0);
    expect(await store.totalXp(), 80);
    final attempts = await store.attempts();
    expect(attempts.map((attempt) => attempt.hintUsed), [true, false]);
    expect(attempts.map((attempt) => attempt.correct), [true, true]);
    expect(await store.cleanRecallCount(), 1);
  });

  test('a failed person can still earn XP on a later correct name', () async {
    final store = MemoryProgressStore();
    final session = WhoAmISession(pack: pack, store: store);
    await session.startNew();
    final personId = session.state.current!.id;
    for (var attempt = 0; attempt < 3; attempt++) {
      session.setDraft('nobody');
      await session.submit();
    }
    expect(await store.totalXp(), 0);

    store.namedSeeds[whoAmIGameId] = 1;
    final retry = WhoAmISession(pack: pack, store: store);
    await retry.startNew();
    expect(retry.state.current!.id, personId);
    retry.setDraft('  ${retry.state.current!.aliases.isEmpty ? retry.state.current!.identity : retry.state.current!.aliases.first}  ');
    await retry.submit();
    expect(retry.state.pending!.xpGranted, 100);
    final attempts = await store.attempts();
    expect(attempts.map((attempt) => attempt.correct), [false, true]);
    expect(attempts.every((attempt) => attempt.questionId == personId), isTrue);
    expect(await store.cleanRecallCount(), 1);
  });

  test('resume returns to the same person and clue', () async {
    final store = MemoryProgressStore();
    final session = WhoAmISession(pack: pack, store: store);
    await session.startNew();
    await session.nextClue();
    final personId = session.state.current!.id;
    await session.pause();

    final restored = WhoAmISession(pack: pack, store: store);
    expect(await restored.resume(), isTrue);
    expect(restored.state.current!.id, personId);
    expect(restored.state.cluesRevealed, 2);
    expect(restored.state.guessesLeft, whoAmIMaxGuesses);
  });
}
