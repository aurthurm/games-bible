import 'dart:io';

import 'package:bible_games/features/gameplay/application/verse_scramble_session.dart';
import 'package:bible_games/features/gameplay/domain/verse_scramble.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final pack = VerseScramblePack.fromJsonString(
    File('assets/packs/verse_scramble_v1.json').readAsStringSync(),
  );

  test('the pack is local practice and tiles rebuild the verse', () {
    expect(pack.practiceOnly, isTrue);
    expect(pack.independentReview, isFalse);
    expect(pack.rightsStatus, 'unresolved-not-for-public-distribution');
    expect(pack.xpCorrect, scrambleXpCorrect);
    expect(pack.xpHinted, scrambleXpHinted);
    expect(pack.items.where((item) => item.withdrawn), isNotEmpty);
    expect(pack.items.where((item) => !item.withdrawn).every((item) => item.book != null), isTrue);
    for (final verse in pack.items) {
      expect(verse.tokens.map((token) => token.text).join(' '), verse.text);
    }
  });

  test('the same seed deals the same verses and skips a withdrawn one', () {
    final first = scrambleSessionForSeed(pack, 2).map((verse) => verse.id).toList();
    expect(scrambleSessionForSeed(pack, 2).map((verse) => verse.id), first);
    expect(first, hasLength(3));
    for (var seed = 0; seed < 8; seed++) {
      final dealt = scrambleSessionForSeed(pack, seed);
      expect(dealt.any((verse) => verse.withdrawn), isFalse);
      expect(dealt.map((verse) => verse.id).toSet(), hasLength(3));
    }
  });

  test('a scramble is stable and is not the original order', () {
    final verse = pack.tryById('scramble-gen-1-1')!;
    final first = scrambledIds(verse, 4);
    expect(scrambledIds(verse, 4), first);
    expect(first, isNot([for (final token in verse.tokens) token.id]));
    expect(first.toSet(), verse.tokens.map((token) => token.id).toSet());
  });

  test('identical words may swap, but case and punctuation may not', () {
    final repeated = pack.tryById('scramble-gen-1-1')!;
    final theIds = [
      for (final token in repeated.tokens)
        if (token.text == 'the') token.id,
    ];
    expect(theIds.length, greaterThan(1));
    final swappedThe = [for (final token in repeated.tokens) token.id];
    final first = swappedThe.indexOf(theIds[0]);
    final second = swappedThe.indexOf(theIds[1]);
    final held = swappedThe[first];
    swappedThe[first] = swappedThe[second];
    swappedThe[second] = held;
    expect(orderMatches(repeated, swappedThe), isTrue);

    final marked = pack.tryById('scramble-gen-1-3')!;
    final original = [for (final token in marked.tokens) token.id];
    String idFor(String text) => marked.tokens.firstWhere((token) => token.text == text).id;
    final caseSwap = [...original];
    final andCapital = caseSwap.indexOf(idFor('And'));
    final andLower = caseSwap.indexOf(idFor('and'));
    final saved = caseSwap[andCapital];
    caseSwap[andCapital] = caseSwap[andLower];
    caseSwap[andLower] = saved;
    expect(orderMatches(marked, caseSwap), isFalse);

    final punctuationSwap = [...original];
    final colon = punctuationSwap.indexOf(idFor('light:'));
    final period = punctuationSwap.indexOf(idFor('light.'));
    final savedLight = punctuationSwap[colon];
    punctuationSwap[colon] = punctuationSwap[period];
    punctuationSwap[period] = savedLight;
    expect(orderMatches(marked, punctuationSwap), isFalse);
    expect(orderMatches(marked, original), isTrue);
  });

  test('a hint places one correct tile and caps the score at 60', () async {
    final store = MemoryProgressStore();
    final session = VerseScrambleSession(pack: pack, store: store);
    await session.startNew();
    final verse = session.state.current!;
    await session.useHint();
    expect(session.state.answerIds.single, verse.tokens.first.id);
    for (final token in verse.tokens.skip(1)) {
      session.moveToAnswer(token.id);
    }
    await session.submit();
    expect(session.state.pending!.correct, isTrue);
    expect(session.state.pending!.xpGranted, 60);
    final attempts = await store.attempts();
    expect(attempts.single.correct, isTrue);
    expect(attempts.single.hintUsed, isTrue);
    expect(attempts.single.gameId, verseScrambleGameId);
    expect(attempts.single.cleanRecall, isFalse);
    expect(await store.cleanRecallCount(), 0);
  });

  test('an unfinished board is not graded, and a wrong board scores 0', () async {
    final store = MemoryProgressStore();
    final session = VerseScrambleSession(pack: pack, store: store);
    await session.startNew();
    await session.submit();
    expect(session.state.pending, isNull);
    expect(session.state.notice, contains('every tile'));

    final verse = session.state.current!;
    for (final token in verse.tokens.reversed) {
      session.moveToAnswer(token.id);
    }
    await session.submit();
    expect(session.state.pending!.correct, isFalse);
    expect(session.state.pending!.xpGranted, 0);
    expect(await store.totalXp(), 0);
    final attempts = await store.attempts();
    expect(attempts.single.correct, isFalse);
    expect(attempts.single.hintUsed, isFalse);
    expect(await store.cleanRecallCount(), 0);
  });

  test('a miss does not block a later success, and a second success adds nothing', () async {
    final store = MemoryProgressStore();
    final session = VerseScrambleSession(pack: pack, store: store);
    await session.startNew();
    final verseId = session.state.current!.id;
    for (final token in session.state.current!.tokens.reversed) {
      session.moveToAnswer(token.id);
    }
    await session.submit();

    store.namedSeeds[verseScrambleGameId] = 1;
    final retry = VerseScrambleSession(pack: pack, store: store);
    await retry.startNew();
    expect(retry.state.current!.id, verseId);
    for (final token in retry.state.current!.tokens) {
      retry.moveToAnswer(token.id);
    }
    await retry.submit();
    expect(retry.state.pending!.xpGranted, 100);

    store.namedSeeds[verseScrambleGameId] = 1;
    final again = VerseScrambleSession(pack: pack, store: store);
    await again.startNew();
    for (final token in again.state.current!.tokens) {
      again.moveToAnswer(token.id);
    }
    await again.submit();
    expect(again.state.pending!.duplicate, isTrue);
    expect(again.state.pending!.xpGranted, 0);
    expect(await store.totalXp(), 100);
    final attempts = await store.attempts();
    expect(attempts.map((attempt) => attempt.correct), [false, true, true]);
    expect(attempts.every((attempt) => !attempt.hintUsed), isTrue);
    expect(await store.cleanRecallCount(), 1);
  });

  test('resume restores the placed tiles', () async {
    final store = MemoryProgressStore();
    final session = VerseScrambleSession(pack: pack, store: store);
    await session.startNew();
    final verseId = session.state.current!.id;
    session.moveToAnswer(session.state.bankIds.first);
    final placed = session.state.answerIds.single;
    await session.pause();

    final restored = VerseScrambleSession(pack: pack, store: store);
    expect(await restored.resume(), isTrue);
    expect(restored.state.current!.id, verseId);
    expect(restored.state.answerIds, [placed]);
  });
}
