import 'package:material_ui/material_ui.dart';

/// One settled question on a results screen.
class RoundScore {
  const RoundScore({
    required this.questionId,
    required this.verse,
    required this.correct,
    required this.hintUsed,
  });

  final String questionId;
  final String verse;
  final bool correct;
  final bool hintUsed;

  bool get cleanRecall => correct && !hintUsed;
}

int cleanRecallsInRound(Iterable<RoundScore> rounds) {
  var count = 0;
  for (final round in rounds) {
    if (round.cleanRecall) count += 1;
  }
  return count;
}

List<RoundScore> versesWaitingInRound(Iterable<RoundScore> rounds) {
  return [for (final round in rounds) if (!round.cleanRecall) round];
}

/// Clean recalls from this round, the verses still waiting, and the book.
List<Widget> learningSummary({required List<RoundScore> rounds, required String? book}) {
  final clean = cleanRecallsInRound(rounds);
  final waiting = versesWaitingInRound(rounds);
  final bookName = book == null || book.isEmpty ? 'All' : book;
  return [
    Text(
      clean == 1 ? '1 clean recall' : '$clean clean recalls',
      key: const Key('clean-recalls'),
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
    ),
    const SizedBox(height: 8),
    const Text('Verses to review', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
    const SizedBox(height: 4),
    if (waiting.isEmpty)
      const Text('None from this round.')
    else
      for (final round in waiting)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(round.verse, key: Key('review-${round.questionId}')),
        ),
    const SizedBox(height: 8),
    Text(bookName, key: const Key('round-book'), style: const TextStyle(fontSize: 16)),
    const SizedBox(height: 16),
  ];
}

class ReviewTheseButton extends StatelessWidget {
  const ReviewTheseButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      key: const Key('review-these'),
      onPressed: onPressed,
      child: const Text('Review these'),
    );
  }
}

class PlaySameBookButton extends StatelessWidget {
  const PlaySameBookButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      key: const Key('play-again'),
      onPressed: onPressed,
      child: const Text('Play again in the same book'),
    );
  }
}
