import '../gameplay/domain/find_the_evidence.dart';
import '../gameplay/domain/finish_the_verse.dart';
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
