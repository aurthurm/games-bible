import 'dart:io';

import 'package:bible_games/features/gameplay/application/play_session.dart';
import 'package:bible_games/features/gameplay/domain/finish_the_verse.dart';
import 'package:bible_games/features/gameplay/domain/pack_note.dart';
import 'package:bible_games/features/home/book_choice.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final pack = FinishTheVersePack.fromJsonString(
    File('assets/packs/finish_the_verse_v1.json').readAsStringSync(),
  );

  test('starter pack matches the engine scoring and stays practice-only', () {
    expect(pack.xpCorrect, xpCorrect);
    expect(pack.xpHinted, xpHinted);
    expect(pack.xpIncorrect, 0);
    expect(pack.practiceOnly, isTrue);
    expect(pack.independentReview, isFalse);
    expect(pack.rightsStatus, 'unresolved-not-for-public-distribution');
    expect(pack.items.where((item) => item.withdrawn), isNotEmpty);
  });

  test('the same seed serves the same six questions and skips withdrawn items', () {
    final first = sessionForSeed(pack, 1).map((item) => item.id).toList();
    final second = sessionForSeed(pack, 1).map((item) => item.id).toList();
    expect(second, first);
    expect(first, hasLength(6));
    expect(first, isNot(contains('jhn-1-1-withdrawn')));
    expect(first.toSet(), hasLength(6));
    for (var seed = 0; seed < 8; seed++) {
      expect(
        sessionForSeed(pack, seed).any((item) => item.withdrawn),
        isFalse,
      );
    }
  });

  test('the same seed deals the same questions inside one book', () {
    expect(booksOnOffer(pack.items.where((item) => !item.withdrawn).map((item) => item.book)), contains('John'));
    final first = sessionForSeed(pack, 3, book: 'John').map((item) => item.id).toList();
    final second = sessionForSeed(pack, 3, book: 'John').map((item) => item.id).toList();
    expect(second, first);
    expect(first.length, inInclusiveRange(3, 6));
    expect(sessionForSeed(pack, 3, book: 'John').map((item) => item.book), everyElement('John'));
    expect(sessionForSeed(pack, 4, book: 'John').map((item) => item.id), isNot(first));
  });

  test('a teaching line is read only when the pack supplies one', () {
    expect(readPackTeaching(const {}), isNull);
    expect(readPackTeaching(const {'teaching': '  '}), isNull);
    expect(readPackTeaching(const {'learned': 'The verse names what God made.'}), 'The verse names what God made.');
    expect(
      readPackTeaching(const {'teaching': 'God gives his Son.', 'learned': 'Unused.'}),
      'God gives his Son.',
    );
    final source = File('assets/packs/finish_the_verse_v1.json').readAsStringSync();
    final withoutLines = source.replaceAll(RegExp(r'\n +"teaching": "[^"]*",'), '');
    final taught = FinishTheVersePack.fromJsonString(
      withoutLines.replaceFirst(
        '"withdrawn": false',
        '"teaching": "This verse says what God gave.", "learned": "Unused.", "withdrawn": false',
      ),
    );
    expect(taught.items.first.teaching, 'This verse says what God gave.');
    expect(taught.items[1].teaching, isNull);
    expect(
      pack.items.first.teaching,
      'This verse says God loved the world and gave his only begotten Son so that believers would not perish, but have everlasting life.',
    );
  });

  test('option order is a stable permutation that still contains the answer', () {
    final question = pack.tryById('jhn-3-16-begotten')!;
    final blank = question.blanks.single;
    final first = orderedOptions(options: blank.options, seed: 3, questionId: question.id, blankIndex: 0);
    final again = orderedOptions(options: blank.options, seed: 3, questionId: question.id, blankIndex: 0);
    expect(again, first);
    expect(first.toSet(), blank.options.toSet());
  });

  test('a correct choice scores 100, a hint scores 60, and a miss scores 0', () {
    final question = pack.tryById('gen-1-1-created')!;
    final correct = gradeQuestion(
      question: question,
      responses: {0: 'created'},
      hintUsed: false,
      exactMemory: false,
    );
    final hinted = gradeQuestion(
      question: question,
      responses: {0: 'created'},
      hintUsed: true,
      exactMemory: false,
    );
    final wrong = gradeQuestion(
      question: question,
      responses: {0: 'imagined'},
      hintUsed: false,
      exactMemory: false,
    );
    expect(correct.xp, 100);
    expect(hinted.xp, 60);
    expect(wrong.xp, 0);
    expect(wrong.correct, isFalse);
  });

  test('an empty choice is not an attempt', () {
    final question = pack.tryById('gen-1-1-created')!;
    final grade = gradeQuestion(
      question: question,
      responses: const {},
      hintUsed: false,
      exactMemory: false,
    );
    expect(grade.accepted, isFalse);
    expect(grade.xp, 0);
  });

  test('practice accepts case, punctuation, and the declared hyphen alias', () {
    final question = pack.tryById('jhn-3-16-only-begotten')!;
    for (final response in ['only begotten', 'Only Begotten', 'only-begotten', ' only begotten! ']) {
      final grade = gradeQuestion(
        question: question,
        responses: {0: response},
        hintUsed: false,
        exactMemory: false,
      );
      expect(grade.correct, isTrue, reason: response);
      expect(grade.xp, 100);
    }
  });

  test('exact memory keeps case and accepts only a declared alias', () {
    final question = pack.tryById('jhn-3-16-only-begotten')!;
    final exact = gradeQuestion(
      question: question,
      responses: {0: 'only begotten'},
      hintUsed: false,
      exactMemory: true,
    );
    final wrongCase = gradeQuestion(
      question: question,
      responses: {0: 'Only Begotten'},
      hintUsed: false,
      exactMemory: true,
    );
    final alias = gradeQuestion(
      question: question,
      responses: {0: 'only-begotten'},
      hintUsed: false,
      exactMemory: true,
    );
    expect(exact.correct, isTrue);
    expect(wrongCase.correct, isFalse);
    expect(alias.correct, isTrue);
  });

  test('a repeated word is blanked at its span, not at the first copy', () {
    const text = 'And the earth was without form, and void';
    final start = text.indexOf(', and ') + 2;
    final blanks = [
      Blank(index: 0, start: start, end: start + 3, answer: 'and', aliases: const [], options: const ['and', 'or', 'but', 'nor']),
    ];
    final spans = presentVerse(text: text, blanks: blanks, filled: const {});
    final shown = spans.map((span) => span.text).join();
    expect(shown.startsWith('And the earth'), isTrue);
    expect(shown.contains('________'), isTrue);
    expect(shown.endsWith(' void'), isTrue);
    expect(text.substring(start, start + 3), 'and');
  });

  test('both blanks must be correct', () {
    final question = pack.tryById('jhn-14-6-way-truth')!;
    final partial = gradeQuestion(
      question: question,
      responses: {0: 'way', 1: 'law'},
      hintUsed: false,
      exactMemory: false,
    );
    final both = gradeQuestion(
      question: question,
      responses: {0: 'way', 1: 'truth'},
      hintUsed: false,
      exactMemory: false,
    );
    expect(partial.correct, isFalse);
    expect(partial.xp, 0);
    expect(both.correct, isTrue);
  });

  test('a miss does not block a later award, and a second success adds nothing', () async {
    final store = MemoryProgressStore();
    final session = PlaySession(pack: pack, store: store);
    await session.startNew(exactMemory: false);
    final questionId = session.state.current!.id;
    session.selectOption(0, 'not-the-answer');
    await session.submit();
    expect(session.state.pending!.xpGranted, 0);
    expect(await store.totalXp(), 0);

    store.seed = 1;
    final retry = PlaySession(pack: pack, store: store);
    await retry.startNew(exactMemory: false);
    expect(retry.state.current!.id, questionId);
    retry.selectOption(0, retry.state.current!.blanks.single.answer);
    await retry.submit();
    expect(retry.state.pending!.xpGranted, 100);

    store.seed = 1;
    final again = PlaySession(pack: pack, store: store);
    await again.startNew(exactMemory: false);
    expect(again.state.current!.id, questionId);
    again.selectOption(0, again.state.current!.blanks.single.answer);
    await again.submit();
    expect(again.state.pending!.duplicate, isTrue);
    expect(again.state.pending!.xpGranted, 0);
    expect(await store.totalXp(), 100);
    final plays = await store.plays();
    expect(plays.map((play) => play.gameId), everyElement(finishTheVerseGameId));
    expect(plays.map((play) => play.xp), [0, 100, 0]);
    final attempts = await store.attempts();
    expect(attempts.map((attempt) => attempt.questionId), everyElement(questionId));
    expect(attempts.map((attempt) => attempt.gameId), everyElement(finishTheVerseGameId));
    expect(attempts.map((attempt) => attempt.correct), [false, true, true]);
    expect(attempts.map((attempt) => attempt.hintUsed), everyElement(isFalse));
    expect(await store.cleanRecallCount(), 1);
  });

  test('a book deal stays inside that book and review replays the question', () async {
    final store = MemoryProgressStore();
    final session = PlaySession(pack: pack, store: store);
    await session.startNew(exactMemory: false, book: 'John');
    expect(session.state.book, 'John');
    expect(session.state.questions.map((item) => item.id), sessionForSeed(pack, 1, book: 'John').map((item) => item.id));
    expect(session.state.questions.map((item) => item.book), everyElement('John'));

    final review = PlaySession(pack: pack, store: store);
    expect(await review.startReview(const ['jhn-3-16-begotten'], book: 'John'), isTrue);
    expect(review.state.book, 'John');
    expect(review.state.questions.single.id, 'jhn-3-16-begotten');
    review.selectOption(0, 'beloved');
    await review.submit();
    expect(review.state.pending!.correct, isFalse);
    expect(review.state.pending!.xpGranted, 0);
    await review.continueRound();
    expect(review.state.phase, PlayPhase.complete);
    expect(review.state.rounds.single.cleanRecall, isFalse);
    expect(review.state.rounds.single.reference, 'John 3:16');
    expect(await store.totalXp(), 0);
  });

  test('XP cannot be negative', () {
    expect(
      () => decideXp(alreadyAwarded: false, proposed: -1, existingEventId: '', newEventId: 'x'),
      throwsArgumentError,
    );
  });

  test('resume restores the unanswered question', () async {
    final store = MemoryProgressStore();
    final session = PlaySession(pack: pack, store: store);
    await session.startNew(exactMemory: true);
    final firstId = session.state.current!.id;
    session.selectOption(0, session.state.current!.blanks.single.answer);
    await session.submit();
    await session.continueRound();
    final secondId = session.state.current!.id;
    await session.pause();

    final restored = PlaySession(pack: pack, store: store);
    expect(await restored.resume(), isTrue);
    expect(restored.state.exactMemory, isTrue);
    expect(restored.state.current!.id, secondId);
    expect(restored.state.rounds.single.questionId, firstId);
    expect(restored.state.sessionXp, 100);
  });
}
