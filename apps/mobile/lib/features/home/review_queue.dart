import '../gameplay/domain/find_the_evidence.dart';
import '../gameplay/domain/finish_the_verse.dart';
import '../gameplay/domain/fsrs.dart';
import '../gameplay/domain/memory_due.dart';
import '../gameplay/domain/verse_scramble.dart';
import '../gameplay/domain/who_am_i.dart';
import '../progress/progress_store.dart';

/// Home suggestion id for a review round. It is not a catalogue game.
const reviewPlayId = 'review';

/// Attempts outside these engines are not a review queue.
const reviewEngineIds = <String>{
  finishTheVerseGameId,
  whoAmIGameId,
  verseScrambleGameId,
  findTheEvidenceGameId,
};

class QueuedReview {
  const QueuedReview({required this.questionId, required this.gameId});

  final String questionId;
  final String gameId;
}

/// Latest attempt for each question in the engine that dealt it.
///
/// A miss or a hinted success stays queued. A later clean success
/// (correct and no hint) clears that pair. An earlier clean success
/// does not clear a later miss, and [countCleanRecalls] does not
/// shrink when a question is queued again.
List<QueuedReview> reviewQueueFrom(Iterable<SettledAttempt> attempts) {
  final latest = <String, SettledAttempt>{};
  for (final attempt in attempts) {
    if (!reviewEngineIds.contains(attempt.gameId)) continue;
    latest['${attempt.gameId}\u0000${attempt.questionId}'] = attempt;
  }
  final ordered = latest.values.toList()
    ..sort((a, b) {
      final time = a.attemptedAt.compareTo(b.attemptedAt);
      if (time != 0) return time;
      final game = a.gameId.compareTo(b.gameId);
      if (game != 0) return game;
      return a.questionId.compareTo(b.questionId);
    });
  return [
    for (final attempt in ordered)
      if (!attempt.cleanRecall)
        QueuedReview(questionId: attempt.questionId, gameId: attempt.gameId),
  ];
}

/// A first miss can be reviewed now. A second miss waits a day, and a later miss waits three days.
List<QueuedReview> dueReviews(Iterable<SettledAttempt> attempts, DateTime now) {
  final queued = reviewQueueFrom(attempts);
  final byPair = <String, List<SettledAttempt>>{};
  for (final attempt in attempts) {
    byPair.putIfAbsent('${attempt.gameId}\u0000${attempt.questionId}', () => []).add(attempt);
  }
  return [
    for (final item in queued)
      if (_isDue(byPair['${item.gameId}\u0000${item.questionId}'] ?? const [], now)) item,
  ];
}

bool _isDue(List<SettledAttempt> history, DateTime now) {
  if (history.isEmpty) return false;
  final misses = history.where((attempt) => !attempt.cleanRecall).length;
  final latest = history.last.attemptedAt;
  final at = DateTime.tryParse(latest)?.toUtc() ?? now.toUtc();
  final wait = misses <= 1
      ? Duration.zero
      : misses == 2
      ? const Duration(days: 1)
      : const Duration(days: 3);
  return !now.toUtc().isBefore(at.add(wait));
}

/// Verses FSRS says are due, as review items. Finish the Verse is preferred, Verse Scramble covers the rest.
List<QueuedReview> memoryReviews(
  Map<String, FsrsCard> cards,
  DateTime now, {
  FinishTheVersePack? finish,
  VerseScramblePack? scramble,
}) {
  return [
    for (final verse in dueVerses(cards, now, finish: finish, scramble: scramble))
      if (verse.finishId != null)
        QueuedReview(questionId: verse.finishId!, gameId: finishTheVerseGameId)
      else
        QueuedReview(questionId: verse.scrambleId!, gameId: verseScrambleGameId),
  ];
}

/// Attempt-based reviews first, then memory reviews that are not already queued.
List<QueuedReview> mergeReviews(List<QueuedReview> first, List<QueuedReview> second) {
  final seen = <String>{};
  return [
    for (final item in [...first, ...second])
      if (seen.add('${item.gameId}\u0000${item.questionId}')) item,
  ];
}
