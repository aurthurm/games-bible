import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bible_games/app/providers.dart';
import 'package:bible_games/app/settings.dart';
import 'package:bible_games/features/gameplay/domain/heads_up.dart';
import 'package:bible_games/features/gameplay/domain/tilt.dart';
import 'package:bible_games/features/gameplay/presentation/heads_up_screen.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

String _whoAmI(List<Map<String, Object?>> items, {bool? hidden}) => jsonEncode({
  'hidden': ?hidden,
  'items': items,
});

Map<String, Object?> _person(String id, String identity, {int? difficulty, bool withdrawn = false, int clues = 4}) => {
  'id': id,
  'identity': identity,
  'difficulty': ?difficulty,
  'withdrawn': withdrawn,
  'clues': [
    for (var index = 0; index < clues; index++) {'text': 'Clue $index of $identity', 'reference': 'Book 1:$index'},
  ],
};

Map<String, Object?> _saying(String id, String answer, {int? difficulty, bool withdrawn = false}) => {
  'id': id,
  'quotation': 'Words of $answer',
  'answer': answer,
  'difficulty': ?difficulty,
  'withdrawn': withdrawn,
  'evidence': {'reference': 'Book 2:1'},
};

String _whoSaid(List<Map<String, Object?>> items) => jsonEncode({'items': items});

List<HeadsUpCard> _cards(int count) => [
  for (var index = 0; index < count; index++)
    HeadsUpCard(
      id: 'card-$index',
      word: 'Word $index',
      hints: ['Hint $index'],
      source: headsUpSourceWhoAmI,
      difficulty: 2,
    ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final realPacks = [
    File('assets/packs/who_am_i_v1.json').readAsStringSync(),
    File('assets/packs/who_said_it_v1.json').readAsStringSync(),
  ];

  group('deck', () {
    test('builds unique cards from the real packs', () {
      final deck = buildHeadsUpDeck(realPacks);

      expect(deck, isNotEmpty);
      expect({for (final card in deck) card.word.toLowerCase()}.length, deck.length);
      expect({for (final card in deck) card.id}.length, deck.length);
      expect(deck.map((card) => card.source).toSet(), {headsUpSourceWhoAmI, headsUpSourceWhoSaidIt});
      for (final card in deck) {
        expect(card.word, isNotEmpty);
        expect(card.hints, isNotEmpty);
        expect(card.difficulty, inInclusiveRange(1, 3));
      }
      for (final level in HeadsUpLevel.values) {
        // ignore: avoid_print
        print('heads-up ${level.label}: ${headsUpFilter(deck, level).length} cards of ${deck.length}');
      }
    });

    test('the real packs do not deal a withdrawn item', () {
      final withdrawn = {
        for (final raw in realPacks)
          for (final item in (jsonDecode(raw) as Map<String, dynamic>)['items'] as List)
            if ((item as Map<String, dynamic>)['withdrawn'] == true) item['id'] as String,
      };
      final dealt = buildHeadsUpDeck(realPacks).map((card) => card.id).toSet();

      expect(dealt.intersection(withdrawn), isEmpty);
    });

    test('reads a person and a speaker from their packs in any order', () {
      final deck = buildHeadsUpDeck([
        _whoSaid([_saying('said-a', 'Moses', difficulty: 3)]),
        _whoAmI([_person('who-a', 'Ruth', difficulty: 1)]),
      ]);

      final speaker = deck.firstWhere((card) => card.id == 'said-a');
      expect(speaker.word, 'Moses');
      expect(speaker.hints, ['Said: "Words of Moses"']);
      expect(speaker.source, headsUpSourceWhoSaidIt);
      expect(speaker.difficulty, 3);
      expect(speaker.reference, 'Book 2:1');
      final person = deck.firstWhere((card) => card.id == 'who-a');
      expect(person.word, 'Ruth');
      expect(person.hints, ['Clue 2 of Ruth', 'Clue 3 of Ruth']);
      expect(person.source, headsUpSourceWhoAmI);
      expect(person.reference, 'Book 1:3');
    });

    test('skips withdrawn items and hidden packs', () {
      final deck = buildHeadsUpDeck([
        _whoAmI([_person('who-a', 'Ruth'), _person('who-b', 'Esther', withdrawn: true)]),
        _whoAmI([_person('who-c', 'Job')], hidden: true),
        _whoSaid([_saying('said-a', 'Moses', withdrawn: true)]),
      ]);

      expect(deck.map((card) => card.word), ['Ruth']);
    });

    test('falls back to medium when the difficulty is missing or out of range', () {
      final deck = buildHeadsUpDeck([
        _whoAmI([_person('who-a', 'Ruth'), _person('who-b', 'Esther', difficulty: 7)]),
        _whoSaid([_saying('said-a', 'Moses')]),
      ]);

      expect(deck.map((card) => card.difficulty), [2, 2, 2]);
    });

    test('keeps the easiest card when two share an answer', () {
      final deck = buildHeadsUpDeck([
        _whoAmI([_person('who-hard', 'Moses', difficulty: 3), _person('who-easy', 'MOSES', difficulty: 1)]),
        _whoSaid([_saying('said-mid', 'moses', difficulty: 2)]),
      ]);

      expect(deck.map((card) => card.id), ['who-easy']);
    });

    test('a person with no clues is not a card', () {
      expect(buildHeadsUpDeck([_whoAmI([_person('who-a', 'Ruth', clues: 0)])]), isEmpty);
    });

    test('the difficulty filter keeps one level or everything', () {
      final deck = buildHeadsUpDeck(realPacks);

      for (final level in [HeadsUpLevel.easy, HeadsUpLevel.medium, HeadsUpLevel.hard]) {
        final filtered = headsUpFilter(deck, level);
        expect(filtered.every((card) => card.difficulty == level.difficulty), isTrue);
      }
      expect(headsUpFilter(deck, HeadsUpLevel.mixed), deck);
      final total = [HeadsUpLevel.easy, HeadsUpLevel.medium, HeadsUpLevel.hard].fold<int>(
        0,
        (sum, level) => sum + headsUpFilter(deck, level).length,
      );
      expect(total, deck.length);
    });

    test('the same seed deals the same order and another seed does not', () {
      final deck = _cards(20);

      expect(headsUpShuffle(deck, 4).map((card) => card.id), headsUpShuffle(deck, 4).map((card) => card.id));
      expect(headsUpShuffle(deck, 4).map((card) => card.id), isNot(headsUpShuffle(deck, 5).map((card) => card.id)));
      expect(headsUpShuffle(deck, 4).length, deck.length);
      expect(deck.first.id, 'card-0');
    });

    test('a real deal is deterministic and has no duplicate cards', () {
      final deck = buildHeadsUpDeck(realPacks);
      final first = headsUpDeal(deck, HeadsUpLevel.mixed, 9);
      final second = headsUpDeal(deck, HeadsUpLevel.mixed, 9);

      expect(first.map((card) => card.id), second.map((card) => card.id));
      expect({for (final card in first) card.id}.length, first.length);
    });
  });

  group('round', () {
    test('waits for start', () {
      final round = HeadsUpRound(_cards(3));

      expect(round.phase, HeadsUpPhase.ready);
      expect(round.current, isNull);
      round.correct();
      round.tick(const Duration(seconds: 1));
      expect(round.results, isEmpty);
      expect(round.remaining, headsUpRoundDuration);
    });

    test('correct and pass advance to the next card', () {
      final cards = _cards(4);
      final round = HeadsUpRound(cards)..start();

      expect(round.phase, HeadsUpPhase.running);
      expect(round.current, cards[0]);
      round.correct();
      expect(round.current, cards[1]);
      round.pass();
      expect(round.current, cards[2]);
      expect(round.score, 1);
      expect(round.results.map((result) => result.outcome), [HeadsUpOutcome.correct, HeadsUpOutcome.passed]);
    });

    test('time up closes the round and marks the current card timeout', () {
      final cards = _cards(4);
      final round = HeadsUpRound(cards)..start();
      round.correct();
      round.tick(const Duration(seconds: 59));

      expect(round.phase, HeadsUpPhase.running);
      expect(round.remainingSeconds, 1);
      round.tick(const Duration(seconds: 1));

      expect(round.phase, HeadsUpPhase.finished);
      expect(round.remaining, Duration.zero);
      expect(round.current, isNull);
      expect(round.results.map((result) => result.card), [cards[0], cards[1]]);
      expect(round.results.last.outcome, HeadsUpOutcome.timeout);
      expect(round.score, 1);
    });

    test('nothing counts after the round has finished', () {
      final round = HeadsUpRound(_cards(3))..start();
      round.tick(const Duration(seconds: 90));
      round.correct();
      round.pass();
      round.tick(const Duration(seconds: 1));

      expect(round.results, hasLength(1));
      expect(round.score, 0);
    });

    test('results keep play order and score counts only correct cards', () {
      final cards = _cards(6);
      final round = HeadsUpRound(cards)..start();
      round.correct();
      round.pass();
      round.correct();
      round.pass();
      round.correct();
      round.tick(headsUpRoundDuration);

      expect(round.results.map((result) => result.card.id), [for (final card in cards) card.id]);
      expect(round.results.map((result) => result.outcome), [
        HeadsUpOutcome.correct,
        HeadsUpOutcome.passed,
        HeadsUpOutcome.correct,
        HeadsUpOutcome.passed,
        HeadsUpOutcome.correct,
        HeadsUpOutcome.timeout,
      ]);
      expect(round.score, 3);
    });

    test('running out of cards ends the round without a timeout', () {
      final round = HeadsUpRound(_cards(2))..start();
      round.correct();
      round.pass();

      expect(round.phase, HeadsUpPhase.finished);
      expect(round.results.map((result) => result.outcome), [HeadsUpOutcome.correct, HeadsUpOutcome.passed]);
    });

    test('an empty deck finishes at start', () {
      final round = HeadsUpRound(const [])..start();

      expect(round.phase, HeadsUpPhase.finished);
      expect(round.results, isEmpty);
    });

    test('ticks count down the seconds left', () {
      final round = HeadsUpRound(_cards(2))..start();
      round.tick(const Duration(milliseconds: 500));

      expect(round.remainingSeconds, 60);
      round.tick(const Duration(seconds: 30));
      expect(round.remainingSeconds, 30);
    });
  });

  group('tilt detector', () {
    test('fires once per tilt and re-arms near upright', () {
      final detector = TiltDetector()..update(0);

      expect(detector.update(-4), isNull);
      expect(detector.update(-8), TiltGesture.down);
      expect(detector.update(-9), isNull);
      expect(detector.update(-5), isNull);
      expect(detector.update(0), isNull);
      expect(detector.update(8), TiltGesture.up);
      expect(detector.update(9), isNull);
    });

    test('ignores a tilt until the phone has been upright', () {
      final detector = TiltDetector();

      expect(detector.update(-9), isNull);
      expect(detector.update(2), isNull);
      expect(detector.update(-9), TiltGesture.down);
      detector.reset();
      expect(detector.update(9), isNull);
    });
  });

  group('screen', () {
    Future<List<String>> loader() async => [
      _whoAmI([_person('who-a', 'Ruth'), _person('who-b', 'Esther'), _person('who-c', 'Job')]),
      _whoSaid([_saying('said-a', 'Moses')]),
    ];

    Future<MemoryProgressStore> open(WidgetTester tester, {Stream<double>? tilt, MemoryProgressStore? withStore}) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = withStore ?? MemoryProgressStore();
      final router = GoRouter(
        initialLocation: '/heads-up',
        routes: [
          GoRoute(path: '/', builder: (context, state) => const Text('Home page')),
          GoRoute(path: '/heads-up', builder: (context, state) => HeadsUpScreen(packLoader: loader)),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            progressStoreProvider.overrideWithValue(store),
            tiltSourceProvider.overrideWithValue(tilt),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      return store;
    }

    Future<void> startRound(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('heads-up-start')));
      await tester.pump();
      expect(find.byKey(const Key('heads-up-word')), findsNothing);
      for (var second = 0; second < 3; second++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(find.byKey(const Key('heads-up-word')), findsOneWidget);
    }

    String word(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('heads-up-word'))).data!;

    testWidgets('setup lists each level with its card count', (tester) async {
      await open(tester);

      expect(find.text('Easy · 0 cards'), findsOneWidget);
      expect(find.text('Medium · 4 cards'), findsOneWidget);
      expect(find.text('Hard · 0 cards'), findsOneWidget);
      expect(find.text('Mixed · 4 cards'), findsOneWidget);
      expect(find.text('Start 60-second round'), findsOneWidget);
      await tester.tap(find.byKey(const Key('heads-up-level-easy')));
      await tester.pump();
      expect(tester.widget<FilledButton>(find.byKey(const Key('heads-up-start'))).onPressed, isNull);
    });

    testWidgets('correct and pass land in the results, then the timer closes the round', (tester) async {
      final store = await open(tester);
      await startRound(tester);

      expect(find.text('60s'), findsOneWidget);
      expect(find.text('Score 0'), findsOneWidget);
      final first = word(tester);
      await tester.tap(find.byKey(const Key('heads-up-correct')));
      await tester.pump();
      expect(find.text('Score 1'), findsOneWidget);
      final second = word(tester);
      await tester.tap(find.byKey(const Key('heads-up-pass')));
      await tester.pump();
      final third = word(tester);
      expect({first, second, third}.length, 3);

      for (var second = 0; second < 30; second++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(find.text('30s'), findsOneWidget);
      for (var second = 0; second < 30; second++) {
        await tester.pump(const Duration(seconds: 1));
      }

      expect(find.byKey(const Key('heads-up-final-score')), findsOneWidget);
      expect(find.text('Score 1'), findsOneWidget);
      expect(find.text('1 of 3 cards guessed.'), findsOneWidget);
      final tiles = [for (var index = 0; index < 3; index++) find.byKey(Key('heads-up-result-$index'))];
      expect(find.descendant(of: tiles[0], matching: find.text(first)), findsOneWidget);
      expect(find.descendant(of: tiles[0], matching: find.textContaining('Correct')), findsOneWidget);
      expect(find.descendant(of: tiles[0], matching: find.byIcon(Icons.check_circle)), findsOneWidget);
      expect(find.descendant(of: tiles[1], matching: find.text(second)), findsOneWidget);
      expect(find.descendant(of: tiles[1], matching: find.textContaining('Passed')), findsOneWidget);
      expect(find.descendant(of: tiles[1], matching: find.byIcon(Icons.skip_next)), findsOneWidget);
      expect(find.descendant(of: tiles[2], matching: find.text(third)), findsOneWidget);
      expect(find.descendant(of: tiles[2], matching: find.textContaining('Time up')), findsOneWidget);
      expect(find.descendant(of: tiles[2], matching: find.byIcon(Icons.timer_outlined)), findsOneWidget);
      expect(store.playLog, hasLength(1));
      expect(store.playLog.single.gameId, headsUpGameId);
      expect(store.playLog.single.xp, 0);
    });

    testWidgets('a hint is hidden until asked for and resets on the next card', (tester) async {
      await open(tester);
      await startRound(tester);

      expect(find.byKey(const Key('heads-up-hint-0')), findsNothing);
      await tester.tap(find.byKey(const Key('heads-up-hint')));
      await tester.pump();
      expect(find.byKey(const Key('heads-up-hint-0')), findsOneWidget);
      await tester.tap(find.byKey(const Key('heads-up-pass')));
      await tester.pump();
      expect(find.byKey(const Key('heads-up-hint-0')), findsNothing);
      expect(find.text('Show a hint'), findsOneWidget);
    });

    testWidgets('using every card ends the round and play again returns to setup', (tester) async {
      final store = await open(tester);
      await startRound(tester);

      for (var index = 0; index < 4; index++) {
        await tester.tap(find.byKey(const Key('heads-up-correct')));
        await tester.pump();
      }

      expect(find.text('Score 4'), findsOneWidget);
      expect(find.text('4 of 4 cards guessed.'), findsOneWidget);
      expect(store.playLog, hasLength(1));
      await tester.tap(find.byKey(const Key('heads-up-again')));
      await tester.pump();
      expect(find.byKey(const Key('heads-up-start')), findsOneWidget);
    });

    group('tilt', () {
      late StreamController<double> sensor;

      setUp(() => sensor = StreamController<double>.broadcast(sync: true));
      tearDown(() => sensor.close());

      Future<void> feed(WidgetTester tester, double reading) async {
        sensor.add(reading);
        await tester.pump();
      }

      Future<void> settle(WidgetTester tester) async {
        await feed(tester, 0);
        await tester.pump(const Duration(seconds: 1));
      }

      testWidgets('tilting down scores and tilting up passes, once per tilt', (tester) async {
        await open(tester, tilt: sensor.stream);
        await startRound(tester);
        await feed(tester, 0);
        expect(find.text('Tilt down for correct, up to pass'), findsOneWidget);

        await feed(tester, -9);
        expect(find.text('Score 1'), findsOneWidget);
        expect(find.widgetWithText(AnimatedSwitcher, 'Correct'), findsOneWidget);
        final afterCorrect = word(tester);

        await feed(tester, -9);
        await feed(tester, -9);
        expect(find.text('Score 1'), findsOneWidget);
        expect(word(tester), afterCorrect);

        await settle(tester);
        await feed(tester, 9);
        expect(find.text('Score 1'), findsOneWidget);
        expect(find.text('Passed'), findsOneWidget);
        expect(word(tester), isNot(afterCorrect));

        await settle(tester);
        await feed(tester, 9);
        await settle(tester);
        await feed(tester, -9);
        for (var second = 0; second < 60; second++) {
          await tester.pump(const Duration(seconds: 1));
        }
        expect(find.byKey(const Key('heads-up-final-score')), findsOneWidget);
        expect(find.text('2 of 4 cards guessed.'), findsOneWidget);
      });

      testWidgets('a held tilt does not repeat until the phone returns upright', (tester) async {
        await open(tester, tilt: sensor.stream);
        await startRound(tester);
        await feed(tester, 0);

        await feed(tester, -9);
        await tester.pump(const Duration(seconds: 2));
        await feed(tester, -9);
        await feed(tester, 9);
        expect(find.text('Score 1'), findsOneWidget);
        expect(find.text('Passed'), findsNothing);

        await settle(tester);
        await feed(tester, -9);
        expect(find.text('Score 2'), findsOneWidget);
      });

      testWidgets('a phone already tilted at the start waits for upright', (tester) async {
        await open(tester, tilt: sensor.stream);
        await startRound(tester);

        await feed(tester, -9);
        expect(find.text('Score 0'), findsOneWidget);
        await feed(tester, 0);
        await feed(tester, -9);
        expect(find.text('Score 1'), findsOneWidget);
      });

      testWidgets('the buttons keep working with tilt on', (tester) async {
        await open(tester, tilt: sensor.stream);
        await startRound(tester);
        await feed(tester, 0);

        await tester.tap(find.byKey(const Key('heads-up-correct')));
        await tester.pump();
        expect(find.text('Score 1'), findsOneWidget);
        await tester.tap(find.byKey(const Key('heads-up-pass')));
        await tester.pump();
        expect(find.text('Score 1'), findsOneWidget);
      });

      testWidgets('the toggle turns tilt off and the setting is kept', (tester) async {
        final store = MemoryProgressStore();
        await open(tester, tilt: sensor.stream, withStore: store);
        expect(find.byKey(const Key('heads-up-tilt')), findsOneWidget);

        await tester.tap(find.byKey(const Key('heads-up-tilt')));
        await tester.pump();
        expect(await store.readMeta(tiltSettingKey), 'off');
        await startRound(tester);

        expect(sensor.hasListener, isFalse);
        expect(find.text('Tilt down for correct, up to pass'), findsNothing);
        await feed(tester, 0);
        await feed(tester, -9);
        expect(find.text('Score 0'), findsOneWidget);
      });

      testWidgets('without a sensor there is no toggle and the buttons work', (tester) async {
        await open(tester);
        expect(find.byKey(const Key('heads-up-tilt')), findsNothing);
        await startRound(tester);

        expect(find.text('Tilt down for correct, up to pass'), findsNothing);
        await tester.tap(find.byKey(const Key('heads-up-correct')));
        await tester.pump();
        expect(find.text('Score 1'), findsOneWidget);
      });

      testWidgets('a sensor error falls back to the buttons', (tester) async {
        await open(tester, tilt: sensor.stream);
        await startRound(tester);
        await feed(tester, 0);

        sensor.addError(StateError('no sensor'));
        await tester.pump();

        expect(find.text('Tilt down for correct, up to pass'), findsNothing);
        await tester.tap(find.byKey(const Key('heads-up-correct')));
        await tester.pump();
        expect(find.text('Score 1'), findsOneWidget);
      });

      testWidgets('finishing the round stops listening to the sensor', (tester) async {
        await open(tester, tilt: sensor.stream);
        await startRound(tester);
        await feed(tester, 0);
        expect(sensor.hasListener, isTrue);

        for (var second = 0; second < 60; second++) {
          await tester.pump(const Duration(seconds: 1));
        }

        expect(find.byKey(const Key('heads-up-final-score')), findsOneWidget);
        expect(sensor.hasListener, isFalse);
      });
    });

    testWidgets('back home leaves for the home route', (tester) async {
      await open(tester);
      await startRound(tester);
      for (var index = 0; index < 4; index++) {
        await tester.tap(find.byKey(const Key('heads-up-pass')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const Key('heads-up-home')));
      await tester.pumpAndSettle();

      expect(find.text('Home page'), findsOneWidget);
    });
  });
}
