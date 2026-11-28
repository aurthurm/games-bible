import 'package:bible_games/features/gameplay/domain/fsrs.dart';
import 'package:flutter_test/flutter_test.dart';

final start = DateTime.utc(2026, 11, 1, 8).millisecondsSinceEpoch;

void near(double actual, double expected, [double tolerance = 0.01]) {
  expect((actual - expected).abs() <= tolerance, isTrue, reason: '$actual is not within $tolerance of $expected');
}

void main() {
  test('the forgetting curve is 90 percent when the elapsed time equals the stability', () {
    expect(fsrsDecay, -0.5);
    near(fsrsFactor, 19 / 81, 1e-12);
    near(fsrsRetrievability(0, 5), 1, 1e-12);
    near(fsrsRetrievability(5, 5), 0.9, 1e-12);
    near(fsrsRetrievability(50, 5), 0.5, 0.1);
    expect(fsrsRetrievability(10, 5) < fsrsRetrievability(2, 5), isTrue);
  });

  test('intervals invert the curve and stay between one day and the maximum', () {
    expect(fsrsIntervalDays(10), 10);
    expect(fsrsIntervalDays(10, retention: 0.8), 24);
    expect(fsrsIntervalDays(0.2), 1);
    expect(fsrsIntervalDays(1000000, maxIntervalDays: 365), 365);
    for (final stability in [1.0, 4.0, 30.0, 200.0]) {
      near(fsrsRetrievability(fsrsIntervalDays(stability).toDouble(), stability), 0.9, 0.06);
    }
  });

  test('the first review seeds stability and difficulty from the first rating', () {
    expect([1, 2, 3, 4].map(fsrsInitialStability).toList(), [0.5701, 1.4436, 4.1386, 10.9355]);
    near(fsrsInitialDifficulty(3), 5.1443, 1e-9);
    near(fsrsInitialDifficulty(1), 5.1443 + 2 * 1.2006, 1e-9);
    near(fsrsInitialDifficulty(4), 5.1443 - 1.2006, 1e-9);
    final card = fsrsReview(null, 3, start);
    near(card.stability, 4.1386, 1e-9);
    expect(card.reps, 1);
    expect(card.lapses, 0);
    expect(card.lastReview, start);
    expect(card.due, start + 4 * fsrsDayMs);
    expect(fsrsReview(null, 1, start).due, start + fsrsDayMs);
    expect(fsrsReview(null, 4, start).due, start + 11 * fsrsDayMs);
  });

  test('a good review at the due time grows stability by the published formula', () {
    final first = fsrsReview(null, 3, start);
    final second = fsrsReview(first, 3, first.due);
    near(second.stability, 14.74, 0.02);
    near(second.difficulty, 5.1443, 1e-9);
    expect(second.reps, 2);
    expect(second.lapses, 0);
    expect(second.due > first.due, isTrue);
  });

  test('ratings order the next stability: easy over good over hard', () {
    final first = fsrsReview(null, 3, start);
    final hard = fsrsReview(first, 2, first.due).stability;
    final good = fsrsReview(first, 3, first.due).stability;
    final easy = fsrsReview(first, 4, first.due).stability;
    expect(hard < good && good < easy, isTrue);
    expect(hard > first.stability, isTrue);
  });

  test('a lapse drops stability, counts the lapse and raises difficulty', () {
    final first = fsrsReview(null, 3, start);
    final grown = fsrsReview(first, 3, first.due);
    final lapsed = fsrsReview(grown, 1, grown.due);
    expect(lapsed.stability < grown.stability, isTrue);
    expect(lapsed.lapses, 1);
    expect(lapsed.difficulty > grown.difficulty, isTrue);
    near(lapsed.stability, 3.04, 0.02);
  });

  test('reviewing late earns more stability than reviewing on time', () {
    final first = fsrsReview(null, 3, start);
    final onTime = fsrsReview(first, 3, first.due).stability;
    final late = fsrsReview(first, 3, first.due + 10 * fsrsDayMs).stability;
    expect(late > onTime, isTrue);
  });

  test('difficulty stays within 1 and 10 however the ratings go', () {
    FsrsCard? card;
    var at = start;
    for (var step = 0; step < 40; step += 1) {
      card = fsrsReview(card, 1, at);
      at += fsrsDayMs;
      expect(card.difficulty >= 1 && card.difficulty <= 10, isTrue);
    }
    expect(card!.difficulty, 10);
    for (var step = 0; step < 60; step += 1) {
      card = card!.copyWith(difficulty: fsrsNextDifficulty(card.difficulty, 4));
    }
    expect(card!.difficulty, 1);
  });

  test('weights and retention can be replaced', () {
    expect(fsrsDefaultWeights.length, 17);
    final strict = fsrsReview(null, 3, start, retention: 0.97);
    final loose = fsrsReview(null, 3, start, retention: 0.8);
    expect(strict.due < loose.due, isTrue);
    expect(fsrsReview(null, 4, start, maxIntervalDays: 3).due, start + 3 * fsrsDayMs);
  });

  test('a verse game result maps to a rating', () {
    expect(memoryRating(correct: false), 1);
    expect(memoryRating(correct: true, hintUsed: true), 2);
    expect(memoryRating(correct: true), 3);
  });

  test('a six review sequence matches the server numbers', () {
    const expected = [
      (4.1386, 5.1443, 1793865600000),
      (15.917007162566597, 5.1443, 1795291200000),
      (23.85106690908712, 5.975770260000001, 1797408000000),
      (3.8107529067018304, 7.608611556588002, 1797796800000),
      (23.10775753531404, 6.687933218239516, 1799827200000),
      (59.32144573784702, 6.632053695739247, 1804968000000),
    ];
    FsrsCard? card;
    var at = start;
    for (var step = 0; step < expected.length; step += 1) {
      card = fsrsReview(card, const [3, 3, 2, 1, 4, 3][step], at);
      near(card.stability, expected[step].$1, 1e-9);
      near(card.difficulty, expected[step].$2, 1e-9);
      expect(card.due, expected[step].$3);
      at = card.due + fsrsDayMs ~/ 2;
    }
    expect(card!.reps, 6);
    expect(card.lapses, 1);
  });
}
