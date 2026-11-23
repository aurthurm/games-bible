import 'package:bible_games/features/gameplay/domain/daily_five.dart';
import 'package:bible_games/features/gameplay/domain/round_rhythm.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a new trail names the first step', () {
    expect(trailStepName(null), 'Step 1 of 5 · Finish the Verse');
    final trail = DailyTrail(
      date: '2026-11-24',
      seed: 1,
      steps: [
        DailyStep(kind: DailyKind.finish, itemId: 'a', title: 'Finish the Verse', done: true, correct: true, xpGranted: 100),
        DailyStep(kind: DailyKind.who, itemId: 'b', title: 'Who Am I?', done: false, correct: false, xpGranted: 0),
      ],
      index: 1,
      completed: false,
    );
    expect(trailStepName(trail), 'Step 2 of 2 · Who Am I?');
    expect(trailStepName(trail.copyWith(index: 2, completed: true)), 'Finished for today');
  });

  test('a right answer marks the supplied span and nothing outside the verse', () {
    const verse = 'Jesus wept.';
    final marked = supportingSpan(text: verse, spanStart: 0, spanEnd: 10, answer: 'John 11:35');
    expect(marked, isNotNull);
    expect(marked!.slice(verse), 'Jesus wept');

    final fromAnswer = supportingSpan(
      text: 'In the beginning God created the heaven and the earth.',
      answer: 'Dawn: the heaven and the earth',
    );
    expect(fromAnswer, isNotNull);
    expect(fromAnswer!.slice('In the beginning God created the heaven and the earth.'), 'the heaven and the earth');

    expect(supportingSpan(text: verse, answer: 'a doctrine the verse does not say'), isNull);
  });

  test('journey steps are finished, current, then locked', () {
    expect(journeyMarks(count: 4, correctPrefix: 0), [
      StepMark.current,
      StepMark.locked,
      StepMark.locked,
      StepMark.locked,
    ]);
    expect(journeyMarks(count: 4, correctPrefix: 2), [
      StepMark.finished,
      StepMark.finished,
      StepMark.current,
      StepMark.locked,
    ]);
    expect(journeyMarks(count: 4, correctPrefix: 4), [
      StepMark.finished,
      StepMark.finished,
      StepMark.finished,
      StepMark.finished,
    ]);
    expect(
      correctPrefixLength(
        ['Dawn', 'Boat', 'Tent', 'Grain'],
        ['Dawn', 'Boat', 'Grain'],
      ),
      2,
    );
  });
}
