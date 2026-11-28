import 'package:bible_games/features/gameplay/domain/chapter_challenge.dart';
import 'package:bible_games/features/gameplay/domain/connections.dart';
import 'package:bible_games/features/gameplay/domain/name_that_book.dart';
import 'package:bible_games/features/gameplay/domain/daily_five.dart';
import 'package:bible_games/features/gameplay/domain/find_the_evidence.dart';
import 'package:bible_games/features/gameplay/domain/finish_the_verse.dart';
import 'package:bible_games/features/gameplay/domain/verse_scramble.dart';
import 'package:bible_games/features/gameplay/domain/who_am_i.dart';
import 'package:bible_games/features/home/play_suggestion.dart';
import 'package:bible_games/features/home/review_queue.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const today = '2026-11-22';

  test('a new device is offered today\'s five, not an unreleased mode', () {
    final next = suggestNextPlay(
      playCounts: const {},
      lastPlayedAt: const {},
      inProgress: const {},
      dailyDoneToday: false,
    );
    expect(next.gameId, dailyFiveGameId);
    expect(next.resume, isFalse);
    expect(next.reason, 'A short mix of the four games.');
    expect(gameListings.map((game) => game.id), isNot(contains('locked-riddle')));
  });

  test('a review queue is offered before another catalogue game', () {
    final next = suggestNextPlay(
      playCounts: const {},
      lastPlayedAt: const {},
      inProgress: const {},
      dailyDoneToday: false,
      queued: const [QueuedReview(questionId: 'psa-23-1', gameId: finishTheVerseGameId)],
    );
    expect(next.gameId, reviewPlayId);
    expect(next.resume, isFalse);
    expect(next.title, 'Review');
    expect(next.reason, '1 verse is waiting for another try.');
  });

  test('an open round is resumed ahead of review', () {
    final next = suggestNextPlay(
      playCounts: const {finishTheVerseGameId: 1},
      lastPlayedAt: const {finishTheVerseGameId: '2026-11-22T10:00:00.000Z'},
      inProgress: const {finishTheVerseGameId},
      dailyDoneToday: false,
      queued: const [
        QueuedReview(questionId: 'psa-23-1', gameId: finishTheVerseGameId),
        QueuedReview(questionId: 'jhn-1-1', gameId: whoAmIGameId),
      ],
    );
    expect(next.gameId, finishTheVerseGameId);
    expect(next.resume, isTrue);
  });

  test('an open round is resumed ahead of the daily trail', () {
    final next = suggestNextPlay(
      playCounts: const {finishTheVerseGameId: 4},
      lastPlayedAt: const {finishTheVerseGameId: '2026-11-22T10:00:00.000Z'},
      inProgress: const {finishTheVerseGameId},
      dailyDoneToday: false,
    );
    expect(next.gameId, finishTheVerseGameId);
    expect(next.resume, isTrue);
    expect(next.reason, 'This round is still open.');
  });

  test('several open rounds resume the one touched most recently', () {
    final next = suggestNextPlay(
      playCounts: const {finishTheVerseGameId: 2, whoAmIGameId: 1},
      lastPlayedAt: const {
        finishTheVerseGameId: '2026-11-22T09:00:00.000Z',
        whoAmIGameId: '2026-11-22T11:00:00.000Z',
      },
      inProgress: const {finishTheVerseGameId, whoAmIGameId, 'family-circle'},
      dailyDoneToday: false,
    );
    expect(next.gameId, whoAmIGameId);
    expect(next.resume, isTrue);
  });

  test('open rounds with no play time follow the catalogue order', () {
    final next = suggestNextPlay(
      playCounts: const {},
      lastPlayedAt: const {},
      inProgress: const {verseScrambleGameId, whoAmIGameId},
      dailyDoneToday: false,
    );
    expect(next.gameId, whoAmIGameId);
  });

  test('a started history still offers today until the trail is finished', () {
    final next = suggestNextPlay(
      playCounts: const {finishTheVerseGameId: 1},
      lastPlayedAt: const {finishTheVerseGameId: '2026-11-22T08:00:00.000Z'},
      inProgress: const {},
      dailyDoneToday: false,
    );
    expect(next.gameId, dailyFiveGameId);
    expect(next.reason, "Today's five is still open.");
  });

  test('after today, the engine never played is suggested', () {
    final next = suggestNextPlay(
      playCounts: const {
        finishTheVerseGameId: 3,
        verseScrambleGameId: 1,
        findTheEvidenceGameId: 1,
        'locked-riddle': 0,
      },
      lastPlayedAt: const {
        finishTheVerseGameId: '2026-11-22T12:00:00.000Z',
        verseScrambleGameId: '2026-11-22T12:01:00.000Z',
        findTheEvidenceGameId: '2026-11-22T12:02:00.000Z',
      },
      inProgress: const {},
      dailyDoneToday: true,
    );
    expect(next.gameId, whoAmIGameId);
    expect(next.resume, isFalse);
    expect(next.reason, 'You have not tried this one yet.');
  });

  test('equal counts go to the game left longest', () {
    final next = suggestNextPlay(
      playCounts: {for (final id in suggestionEngineIds) id: 2},
      lastPlayedAt: {
        for (final id in suggestionEngineIds) id: '2026-11-22T12:00:00.000Z',
        whoAmIGameId: '2026-11-20T12:00:00.000Z',
      },
      inProgress: const {},
      dailyDoneToday: true,
    );
    expect(next.gameId, whoAmIGameId);
    expect(next.reason, 'It has been the longest since you played this.');
  });

  test('the least played engine is suggested when every engine has a play', () {
    final next = suggestNextPlay(
      playCounts: {for (final id in suggestionEngineIds) id: id == whoAmIGameId ? 2 : 6},
      lastPlayedAt: {for (final id in suggestionEngineIds) id: '2026-11-22T12:00:00.000Z'},
      inProgress: const {},
      dailyDoneToday: true,
    );
    expect(next.gameId, whoAmIGameId);
    expect(next.reason, 'You have played this less than the others.');
  });

  test('yesterday\'s trail does not count as today', () {
    expect(
      dailyRoundIsOpen(trailDate: '2026-11-21', completed: false, today: today),
      isFalse,
    );
    expect(
      dailyIsDoneToday(trailDate: '2026-11-21', completed: true, today: today),
      isFalse,
    );
    expect(
      dailyRoundIsOpen(trailDate: today, completed: false, today: today),
      isTrue,
    );
    expect(
      dailyIsDoneToday(trailDate: today, completed: true, today: today),
      isTrue,
    );
    expect(dailyRoundIsOpen(trailDate: null, completed: null, today: today), isFalse);
  });

  test('only categories with a playable game are offered', () {
    final offered = categoriesOnOffer(gameListings);
    expect(offered.map((category) => category.id), [
      categoryToday,
      categoryRecall,
      categoryPeople,
      categoryOrder,
      categoryEvidence,
      categoryGroups,
      categoryWords,
    ]);
    expect(offered.map((category) => category.id), contains(categoryWords));
  });

  test('a category shows its games and All keeps catalogue order', () {
    expect(gamesForCategory(gameListings, categoryRecall).map((game) => game.id), [
      finishTheVerseGameId,
      chapterGameId,
      nameThatBookGameId,
      'memory-ladder',
      'daily-reference',
      'section-guess',
      'verse-repair',
      'verse-reference',
      'adaptive-duel',
    ]);
    expect(gamesForCategory(gameListings, categoryGroups).map((game) => game.id), contains(connectionsGameId));
    expect(gamesForCategory(gameListings, categoryWords), isNotEmpty);
    expect(
      gamesForCategory(gameListings, allGamesCategory).map((game) => game.id),
      gameListings.map((game) => game.id),
    );
  });

  test('a heading appears once a category has more than one game', () {
    expect(categoryHeadings(gameListings).map((category) => category.id), [
      categoryRecall,
      categoryPeople,
      categoryOrder,
      categoryEvidence,
      categoryGroups,
      categoryWords,
    ]);
    final withAnother = [
      ...gameListings,
      const GameListing(
        id: 'who-said-it',
        title: 'Who Said It?',
        summary: 'Name the speaker.',
        categoryId: categoryRecall,
      ),
    ];
    expect(categoryHeadings(withAnother).map((category) => category.id), contains(categoryRecall));
    expect(categoriesOnOffer(withAnother).map((category) => category.id), contains(categoryRecall));
    expect(gamesForCategory(withAnother, categoryRecall).map((game) => game.id), [
      finishTheVerseGameId,
      chapterGameId,
      nameThatBookGameId,
      'memory-ladder',
      'daily-reference',
      'section-guess',
      'verse-repair',
      'verse-reference',
      'adaptive-duel',
      'who-said-it',
    ]);
  });

  test('a later play replaces an earlier timestamp for the same game', () {
    final summary = summarizePlays(const [
      PlayRecord(gameId: whoAmIGameId, xp: 20, playedAt: '2026-11-22T12:00:00.000Z'),
      PlayRecord(gameId: whoAmIGameId, xp: 100, playedAt: '2026-11-22T08:00:00.000Z'),
      PlayRecord(gameId: finishTheVerseGameId, xp: 0, playedAt: '2026-11-22T09:00:00.000Z'),
    ]);
    expect(summary.counts[whoAmIGameId], 2);
    expect(summary.counts[finishTheVerseGameId], 1);
    expect(summary.lastPlayedAt[whoAmIGameId], '2026-11-22T12:00:00.000Z');
  });
}
