import 'package:bible_games/features/gameplay/domain/daily_reference.dart';
import 'package:bible_games/features/gameplay/domain/finish_the_verse.dart';
import 'package:bible_games/features/gameplay/domain/memory_ladder.dart';
import 'package:bible_games/features/gameplay/domain/pair_match.dart';
import 'package:bible_games/features/gameplay/domain/section_guess.dart';
import 'package:bible_games/features/home/book_choice.dart';
import 'package:bible_games/features/home/review_queue.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a book filter accepts a testament as well as one book', () {
    expect(inChosenBook('Genesis', choiceOldTestament), isTrue);
    expect(inChosenBook('John', choiceOldTestament), isFalse);
    expect(inChosenBook('John', choiceNewTestament), isTrue);
    expect(inChosenBook('Psalm', 'Psalm'), isTrue);
    expect(inChosenBook('Psalm', ''), isTrue);
  });

  test('the memory ladder hides every other word and then the first letters', () {
    const words = ['The', 'LORD', 'is', 'my', 'shepherd'];
    expect(alternateWordsMatch(words, {1: 'lord', 3: 'my'}), isTrue);
    expect(alternateWordsMatch(words, {1: 'king', 3: 'my'}), isFalse);
    expect(verseInitials(words), 'tlims');
    expect(initialsMatch(words, 'T L I M S'), isTrue);
    expect(ladderText('A Psalm of David. The LORD [is] my shepherd;'), 'The LORD is my shepherd;');
  });

  test('a daily reference hint narrows the guess', () {
    const question = VerseQuestion(
      id: 'psa-23-1',
      reference: 'Psalm 23:1',
      verseId: 'kjv:PSA.23.1',
      text: 'The LORD is my shepherd; I shall not want.',
      kind: PromptKind.selectOne,
      blanks: [],
      withdrawn: false,
      book: 'Psalm',
    );
    expect(
      referenceHint(question, const ReferenceAttempt(book: 'Genesis', chapter: 1, verse: 1)),
      'The book comes later in the Bible.',
    );
    expect(
      referenceHint(question, const ReferenceAttempt(book: 'Psalm', chapter: 23, verse: 1)),
      'That is the reference.',
    );
    expect(referenceMatches(question, const ReferenceAttempt(book: 'Psalm', chapter: 20, verse: 1)), isFalse);
  });

  test('a section question uses the book the verse belongs to', () {
    expect(bibleSection('Genesis'), 'Law');
    expect(bibleSection('Psalm'), 'Poetry');
    expect(bibleSection('John'), 'Gospels');
    expect(bibleSection('Romans'), 'Letters');
  });

  test('a pair matches only the name and its own clue', () {
    const name = PairCard(pairId: 'jonah', face: 'Jonah', nameSide: true);
    const clue = PairCard(pairId: 'jonah', face: 'A great fish', nameSide: false);
    const other = PairCard(pairId: 'ruth', face: 'Ruth', nameSide: true);
    expect(pairMatches(name, clue), isTrue);
    expect(pairMatches(name, other), isFalse);
    expect(pairMatches(name, name), isFalse);
  });

  test('a second miss waits a day and a later miss waits three days', () {
    final first = SettledAttempt(
      questionId: 'psa-23-1',
      gameId: finishTheVerseGameId,
      correct: false,
      hintUsed: false,
      attemptedAt: '2026-11-24T00:00:00.000Z',
    );
    final again = SettledAttempt(
      questionId: 'psa-23-1',
      gameId: finishTheVerseGameId,
      correct: false,
      hintUsed: false,
      attemptedAt: '2026-11-24T12:00:00.000Z',
    );
    final third = SettledAttempt(
      questionId: 'psa-23-1',
      gameId: finishTheVerseGameId,
      correct: false,
      hintUsed: false,
      attemptedAt: '2026-11-25T12:00:00.000Z',
    );
    final now = DateTime.utc(2026, 11, 24, 18);
    expect(dueReviews([first], now), hasLength(1));
    expect(dueReviews([first, again], now), isEmpty);
    expect(dueReviews([first, again], DateTime.utc(2026, 11, 25, 12)), hasLength(1));
    expect(dueReviews([first, again, third], DateTime.utc(2026, 11, 26, 12)), isEmpty);
    expect(dueReviews([first, again, third], DateTime.utc(2026, 11, 28, 12)), hasLength(1));
  });
}
