import 'dart:math';

/// FSRS-4.5 with the published default weights, a port of services/api/src/fsrs.ts.
///
/// Ratings: 1 Again, 2 Hard, 3 Good, 4 Easy. Times are epoch milliseconds so the
/// numbers match the server exactly. Intervals are whole days, at least one.
const fsrsDefaultWeights = <double>[
  0.5701,
  1.4436,
  4.1386,
  10.9355,
  5.1443,
  1.2006,
  0.8627,
  0.0362,
  1.629,
  0.1342,
  1.0166,
  2.1174,
  0.0839,
  0.3204,
  1.4676,
  0.219,
  2.8237,
];

const fsrsDecay = -0.5;
const fsrsFactor = 19 / 81;
const fsrsDayMs = 86400000;

class FsrsCard {
  const FsrsCard({
    required this.stability,
    required this.difficulty,
    required this.reps,
    required this.lapses,
    required this.lastReview,
    required this.due,
  });

  final double stability;
  final double difficulty;
  final int reps;
  final int lapses;
  final int lastReview;
  final int due;

  FsrsCard copyWith({double? difficulty}) {
    return FsrsCard(
      stability: stability,
      difficulty: difficulty ?? this.difficulty,
      reps: reps,
      lapses: lapses,
      lastReview: lastReview,
      due: due,
    );
  }

  double retrievabilityAt(int at) => fsrsRetrievability((at - lastReview) / fsrsDayMs, stability);

  bool dueAt(int at) => at >= due;
}

bool isFsrsRating(Object? value) => value == 1 || value == 2 || value == 3 || value == 4;

double fsrsRetrievability(double elapsedDays, double stability) {
  return pow(1 + (fsrsFactor * max(0, elapsedDays)) / stability, fsrsDecay).toDouble();
}

int fsrsIntervalDays(double stability, {double retention = 0.9, int maxIntervalDays = 36500}) {
  final days = (stability / fsrsFactor) * (pow(retention, 1 / fsrsDecay) - 1);
  return min(maxIntervalDays, max(1, days.round()));
}

double fsrsInitialStability(int rating, {List<double> weights = fsrsDefaultWeights}) {
  return max(0.1, weights[rating - 1]);
}

double fsrsInitialDifficulty(int rating, {List<double> weights = fsrsDefaultWeights}) {
  return (weights[4] - (rating - 3) * weights[5]).clamp(1, 10).toDouble();
}

double fsrsNextDifficulty(double difficulty, int rating, {List<double> weights = fsrsDefaultWeights}) {
  final stepped = difficulty - weights[6] * (rating - 3);
  return (weights[7] * fsrsInitialDifficulty(3, weights: weights) + (1 - weights[7]) * stepped).clamp(1, 10).toDouble();
}

double fsrsRecallStability(
  double difficulty,
  double stability,
  double recall,
  int rating, {
  List<double> weights = fsrsDefaultWeights,
}) {
  final hard = rating == 2 ? weights[15] : 1;
  final easy = rating == 4 ? weights[16] : 1;
  final gain =
      exp(weights[8]) *
      (11 - difficulty) *
      pow(stability, -weights[9]) *
      (exp((1 - recall) * weights[10]) - 1) *
      hard *
      easy;
  return stability * (1 + gain);
}

double fsrsLapseStability(
  double difficulty,
  double stability,
  double recall, {
  List<double> weights = fsrsDefaultWeights,
}) {
  final next =
      weights[11] *
      pow(difficulty, -weights[12]) *
      (pow(stability + 1, weights[13]) - 1) *
      exp((1 - recall) * weights[14]);
  return max(0.1, next.toDouble());
}

FsrsCard fsrsReview(
  FsrsCard? card,
  int rating,
  int at, {
  List<double> weights = fsrsDefaultWeights,
  double retention = 0.9,
  int maxIntervalDays = 36500,
}) {
  int schedule(double stability) =>
      at + fsrsIntervalDays(stability, retention: retention, maxIntervalDays: maxIntervalDays) * fsrsDayMs;
  if (card == null) {
    final stability = fsrsInitialStability(rating, weights: weights);
    return FsrsCard(
      stability: stability,
      difficulty: fsrsInitialDifficulty(rating, weights: weights),
      reps: 1,
      lapses: 0,
      lastReview: at,
      due: schedule(stability),
    );
  }
  final recall = fsrsRetrievability((at - card.lastReview) / fsrsDayMs, card.stability);
  final lapsed = rating == 1;
  final stability = lapsed
      ? fsrsLapseStability(card.difficulty, card.stability, recall, weights: weights)
      : fsrsRecallStability(card.difficulty, card.stability, recall, rating, weights: weights);
  return FsrsCard(
    stability: stability,
    difficulty: fsrsNextDifficulty(card.difficulty, rating, weights: weights),
    reps: card.reps + 1,
    lapses: card.lapses + (lapsed ? 1 : 0),
    lastReview: at,
    due: schedule(stability),
  );
}

/// Rating for one verse game result: a clean recall is Good, a hinted one Hard, a miss Again.
int memoryRating({required bool correct, bool hintUsed = false}) {
  if (!correct) return 1;
  return hintUsed ? 2 : 3;
}
