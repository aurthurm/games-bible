import 'package:bible_games/features/gameplay/domain/find_the_evidence.dart';
import 'package:bible_games/features/gameplay/domain/finish_the_verse.dart';
import 'package:bible_games/features/gameplay/domain/verse_scramble.dart';
import 'package:bible_games/features/gameplay/domain/who_am_i.dart';
import 'package:bible_games/features/home/review_queue.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the latest attempt decides the queue and a later miss keeps a clean recall', () async {
    final store = MemoryProgressStore();
    var ticks = 0;
    store.clock = () => DateTime.utc(2026, 11, 24, 3, ticks++);

    await store.recordAttempt(
      questionId: 'psa-23-1',
      gameId: finishTheVerseGameId,
      correct: false,
      hintUsed: false,
    );
    await store.recordAttempt(
      questionId: 'jhn-1-1',
      gameId: verseScrambleGameId,
      correct: true,
      hintUsed: true,
    );
    await store.recordAttempt(
      questionId: 'gen-1-1',
      gameId: whoAmIGameId,
      correct: true,
      hintUsed: false,
    );
    await store.recordAttempt(
      questionId: 'gen-1-1',
      gameId: whoAmIGameId,
      correct: false,
      hintUsed: false,
    );
    await store.recordAttempt(
      questionId: 'other',
      gameId: 'name-that-book',
      correct: false,
      hintUsed: false,
    );
    await store.awardXp(questionId: 'psa-23-1', xp: 100, seed: 1, mode: 'practice');

    expect(await store.cleanRecallCount(), 1);
    expect(reviewQueueFrom(await store.attempts()).map((item) => '${item.gameId}:${item.questionId}'), [
      '$finishTheVerseGameId:psa-23-1',
      '$verseScrambleGameId:jhn-1-1',
      '$whoAmIGameId:gen-1-1',
    ]);
    expect(await store.attempts(), hasLength(5));
    expect(await store.totalXp(), 100);

    await store.recordAttempt(
      questionId: 'psa-23-1',
      gameId: finishTheVerseGameId,
      correct: true,
      hintUsed: false,
    );
    expect(await store.cleanRecallCount(), 2);
    expect(reviewQueueFrom(await store.attempts()).map((item) => item.questionId), ['jhn-1-1', 'gen-1-1']);
  });

  test('a clean success in another engine does not clear this engine', () async {
    final attempts = [
      SettledAttempt(
        questionId: 'same',
        gameId: findTheEvidenceGameId,
        correct: false,
        hintUsed: false,
        attemptedAt: '2026-11-24T00:00:00.000Z',
      ),
      SettledAttempt(
        questionId: 'same',
        gameId: finishTheVerseGameId,
        correct: true,
        hintUsed: false,
        attemptedAt: '2026-11-24T00:01:00.000Z',
      ),
    ];
    expect(countCleanRecalls(attempts), 1);
    expect(reviewQueueFrom(attempts).single.gameId, findTheEvidenceGameId);
  });
}
