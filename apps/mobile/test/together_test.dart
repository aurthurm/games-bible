import 'package:bible_games/app/providers.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:bible_games/features/together/league_section.dart';
import 'package:bible_games/features/together/live_round.dart';
import 'package:bible_games/features/together/room_api.dart';
import 'package:bible_games/features/together/together_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_api.dart';

Map<String, Object?> snapshot({
  String status = 'playing',
  bool revealed = false,
  bool host = true,
  int roundSeconds = 20,
  int secondsToDeadline = 20,
  int serverSkewSeconds = 0,
  Map<String, Object?>? yours,
  bool finished = false,
}) {
  final server = DateTime.now().toUtc().add(Duration(seconds: serverSkewSeconds));
  return {
    'roomId': 'room_1',
    'code': 'ABCD',
    'status': finished ? 'finished' : status,
    'youAreHost': host,
    'scoring': {'rule': 2, 'maxPoints': 1000},
    'roundSeconds': roundSeconds,
    'deadlineAt': status == 'playing' && !revealed && !finished
        ? server.add(Duration(seconds: secondsToDeadline)).toIso8601String()
        : null,
    'serverTime': server.toIso8601String(),
    'question': status == 'playing'
        ? {
            'itemId': 'q1',
            'prompt': 'Who built the ark?',
            'options': ['Noah', 'Moses'],
            'position': 0,
          }
        : null,
    'answeredPlayerIds': yours == null ? <String>[] : ['p1'],
    'revealed': revealed || finished,
    'yourAnswer': yours,
    'reveal': revealed || finished
        ? {
            'itemId': 'q1',
            'evidence': [
              {'reference': 'Genesis 6:14', 'verseId': 'v'},
            ],
          }
        : null,
    'totals': revealed || finished
        ? [
            {'playerId': 'p1', 'points': 920},
            {'playerId': 'p2', 'points': 500},
          ]
        : null,
    'roster': [
      {'playerId': 'p1', 'displayName': 'Ann', 'state': 'joined', 'host': true},
      {'playerId': 'p2', 'displayName': 'Ben', 'state': 'joined', 'host': false},
    ],
  };
}

Map<String, Object?> leagueJson() => {
  'slug': 'global',
  'name': 'Global',
  'week': '2026-W48',
  'startsAt': '2026-11-23T00:00:00.000Z',
  'endsAt': '2026-11-30T00:00:00.000Z',
  'entries': [
    {'rank': 1, 'playerId': 'p2', 'displayName': 'Ben', 'xp': 400, 'you': false},
    {'rank': 2, 'playerId': 'p1', 'displayName': 'Ann', 'xp': 250, 'you': true},
    {'rank': 2, 'playerId': 'p3', 'displayName': 'Cy', 'xp': 250, 'you': false},
  ],
  'you': {'rank': 2, 'xp': 250},
};

void main() {
  group('speed scoring and the countdown', () {
    test('points fall from 1000 to 500 across the round and stay flat for old rooms', () {
      expect(roomPoints(2, 0, 20000), 1000);
      expect(roomPoints(2, 10000, 20000), 750);
      expect(roomPoints(2, 20000, 20000), 500);
      expect(roomPoints(2, 40000, 20000), 500);
      expect(roomPoints(1, 5000, 20000), 100);
    });

    test('the countdown follows the server clock, not the phone clock', () {
      final room = RoomSnapshot.parse(snapshot(secondsToDeadline: 20, serverSkewSeconds: 600))!;
      final received = DateTime.now();
      final clock = RoundClock.from(room, received)!;
      expect(clock.secondsLeft(received), inInclusiveRange(19, 20));
      expect(clock.secondsLeft(received.add(const Duration(seconds: 5))), inInclusiveRange(14, 15));
      expect(clock.secondsLeft(received.add(const Duration(seconds: 25))), 0);
      expect(clock.pointsNow(received, 2), inInclusiveRange(990, 1000));
      expect(clock.pointsNow(received.add(const Duration(seconds: 10)), 2), inInclusiveRange(745, 755));
      expect(clock.fractionLeft(received.add(const Duration(seconds: 30))), 0);
    });

    test('a revealed room has no clock', () {
      final room = RoomSnapshot.parse(snapshot(revealed: true))!;
      expect(room.deadlineAt, isNull);
      expect(RoundClock.from(room, DateTime.now()), isNull);
      expect(room.standings().map((row) => row.$2), ['Ann', 'Ben']);
    });

    test('tournament and league replies are read', () {
      final tournament = TournamentView.parse({
        'tournamentId': 'trn_1',
        'name': 'Youth night',
        'code': 'XYZ9',
        'status': 'finished',
        'roomId': 'room_1',
        'roomCode': 'ABCD',
        'roster': [
          {'playerId': 'p1', 'displayName': 'Ann'},
        ],
        'standings': [
          {'rank': 1, 'playerId': 'p1', 'displayName': 'Ann', 'points': 2400},
        ],
      })!;
      expect(tournament.roomCode, 'ABCD');
      expect(tournament.standings!.single.points, 2400);
      final league = LeagueView.parse(leagueJson())!;
      expect(league.entries.map((entry) => entry.rank), [1, 2, 2]);
      expect(league.youListed, isTrue);
    });
  });

  group('screens', () {
    Future<MemoryProgressStore> pump(WidgetTester tester, FakeApi api, {String mode = 'live-quiz'}) async {
      tester.view.physicalSize = const Size(1080, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = MemoryProgressStore();
      store.meta['server_url'] = 'http://fake';
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            progressStoreProvider.overrideWithValue(store),
            roomApiFactoryProvider.overrideWithValue((url) => api),
          ],
          child: MaterialApp(home: TogetherScreen(mode: mode)),
        ),
      );
      await tester.pumpAndSettle();
      return store;
    }

    testWidgets('the league lists weekly ranks and marks you', (tester) async {
      await pump(
        tester,
        FakeApi((method, path, body, token) {
          if (path == '/v1/tenants/global/league') return leagueJson();
          throw RoomApiException('unexpected $path');
        }),
      );
      expect(find.byKey(const Key('league-week')), findsOneWidget);
      expect(find.textContaining('2026-W48'), findsOneWidget);
      expect(find.byKey(const Key('league-row-1-Ben')), findsOneWidget);
      expect(find.byKey(const Key('league-row-2-Ann')), findsOneWidget);
      expect(find.byKey(const Key('league-row-2-Cy')), findsOneWidget);
      expect(find.text('Ann (you)'), findsOneWidget);
      expect(find.bySemanticsLabel('2. Ann (you), 250 XP'), findsOneWidget);
    });

    testWidgets('a league the server refuses shows its reason', (tester) async {
      await pump(
        tester,
        FakeApi((method, path, body, token) => throw RoomApiException('That group was not found.', statusCode: 404)),
      );
      expect(find.byKey(const Key('league-problem')), findsOneWidget);
      expect(find.text('That group was not found.'), findsOneWidget);
    });

    testWidgets('the league needs a saved server address', (tester) async {
      tester.view.physicalSize = const Size(1080, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [progressStoreProvider.overrideWithValue(MemoryProgressStore())],
          child: const MaterialApp(
            home: Scaffold(body: LeagueSection(slug: 'global')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Save a room server address to see the weekly league.'), findsOneWidget);
    });

    testWidgets('a live quiz shows the countdown and speed-weighted points, then the reveal', (tester) async {
      var stage = 'lobby';
      var answered = false;
      final calls = <String>[];
      final store = await pump(
        tester,
        FakeApi((method, path, body, token) {
          calls.add('$method $path');
          switch (path) {
            case '/v1/catalogue':
              return {
                'games': [
                  {'id': 'true-false', 'kind': 'choose', 'live': true, 'hidden': false},
                ],
              };
            case '/v1/tenants/global/league':
              return leagueJson();
            case '/v1/tenants/global/rooms':
              expect(body!['gameId'], 'true-false');
              return {'roomId': 'room_1', 'code': 'ABCD', 'status': 'lobby'};
            case '/v1/rooms/room_1':
              if (stage == 'lobby') return snapshot(status: 'lobby');
              if (stage == 'revealed') return snapshot(revealed: true, yours: {'correct': true, 'points': 920});
              return snapshot(yours: answered ? {'correct': true, 'points': 920} : null);
            case '/v1/rooms/room_1/start':
              stage = 'playing';
              return snapshot();
            case '/v1/rooms/room_1/answers':
              expect(body!['answer'], 'Noah');
              expect(body['itemId'], 'q1');
              answered = true;
              return {'correct': true, 'points': 920, 'duplicate': false};
            case '/v1/rooms/room_1/reveal':
              stage = 'revealed';
              return {'itemId': 'q1'};
          }
          throw RoomApiException('unexpected $path');
        }),
      );
      expect(store.meta['server_url'], 'http://fake');

      await tester.tap(find.byKey(const Key('together-create')));
      await tester.pumpAndSettle();
      expect(find.text('PIN ABCD'), findsOneWidget);
      expect(find.byKey(const Key('together-start')), findsOneWidget);

      await tester.tap(find.byKey(const Key('together-start')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('room-prompt')), findsOneWidget);
      final seconds = tester.widget<Text>(find.byKey(const Key('room-countdown'))).data!;
      expect(RegExp(r'^(19|20)s$').hasMatch(seconds), isTrue, reason: seconds);
      final worth = tester.widget<Text>(find.byKey(const Key('room-worth'))).data!;
      expect(RegExp(r'^Worth (99\d|1000) points now$').hasMatch(worth), isTrue, reason: worth);
      expect(find.bySemanticsLabel(RegExp(r'Time left: 2?\d seconds')), findsOneWidget);

      await tester.tap(find.byKey(const Key('room-option-Noah')));
      await tester.pumpAndSettle();
      expect(find.text('Correct. +920 points.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('room-reveal')));
      await tester.pumpAndSettle();
      expect(find.text('Passage: Genesis 6:14'), findsOneWidget);
      expect(find.byKey(const Key('room-standings')), findsOneWidget);
      expect(find.text('920 pts'), findsOneWidget);
      expect(find.byKey(const Key('room-next')), findsOneWidget);
    });

    testWidgets('a tournament shows its join code, then the room and the final standings', (tester) async {
      var started = false;
      var finished = false;
      Map<String, Object?> view() => {
        'tournamentId': 'trn_1',
        'name': 'Youth night',
        'code': 'JOIN42',
        'status': finished ? 'finished' : (started ? 'playing' : 'open'),
        'roomId': started ? 'room_1' : null,
        'roomCode': started ? 'ROOM7' : null,
        'roster': [
          {'playerId': 'p1', 'displayName': 'Ann'},
          {'playerId': 'p2', 'displayName': 'Ben'},
        ],
        'standings': finished
            ? [
                {'rank': 1, 'playerId': 'p1', 'displayName': 'Ann', 'points': 2400},
                {'rank': 2, 'playerId': 'p2', 'displayName': 'Ben', 'points': 1400},
              ]
            : null,
      };
      await pump(
        tester,
        FakeApi((method, path, body, token) {
          switch (path) {
            case '/v1/catalogue':
              return {'games': <Object?>[]};
            case '/v1/tenants/global/league':
              return leagueJson();
            case '/v1/tenants/global/tournaments':
              expect(body!['gameId'], 'true-false');
              return view();
            case '/v1/tournaments/trn_1':
              return view();
            case '/v1/tournaments/trn_1/start':
              started = true;
              return view();
            case '/v1/rooms/room_1':
              return snapshot(status: 'lobby');
          }
          throw RoomApiException('unexpected $path');
        }),
        mode: 'church-tournament',
      );
      await tester.tap(find.byKey(const Key('together-create')));
      await tester.pumpAndSettle();
      expect(find.text('Join code JOIN42'), findsOneWidget);
      expect(find.text('Ann'), findsWidgets);
      expect(find.text('Ben'), findsWidgets);
      expect(find.byKey(const Key('tournament-standings')), findsNothing);

      await tester.tap(find.byKey(const Key('tournament-start')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Room ROOM7 is running'), findsOneWidget);
      expect(find.byKey(const Key('room-card')), findsOneWidget);

      finished = true;
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tournament-standings')), findsOneWidget);
      expect(find.text('2400 pts'), findsOneWidget);
      expect(find.bySemanticsLabel('1. Ann, 2400 points'), findsOneWidget);
    });

    testWidgets('without a saved address create explains what is missing', (tester) async {
      tester.view.physicalSize = const Size(1080, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [progressStoreProvider.overrideWithValue(MemoryProgressStore())],
          child: const MaterialApp(home: TogetherScreen(mode: 'live-quiz')),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('together-create')));
      await tester.pumpAndSettle();
      expect(find.text('Save a room server address first.'), findsOneWidget);
    });
  });
}
