import 'dart:convert';
import 'dart:io';

import 'package:bible_games/app/providers.dart';
import 'package:bible_games/features/gameplay/domain/map_explorer.dart';
import 'package:bible_games/features/gameplay/presentation/map_explorer_screen.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

String _asset() => File('assets/data/bible_places.json').readAsStringSync();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('distance and score', () {
    test('haversine matches known distances', () {
      expect(haversineKm(0, 0, 0, 0), 0);
      expect(haversineKm(0, 0, 0, 1), closeTo(111.19, 0.05));
      expect(haversineKm(51.5074, -0.1278, 48.8566, 2.3522), closeTo(343.5, 2));
      expect(haversineKm(31.7767, 35.2342, 31.7043, 35.2076), closeTo(8.4, 1));
      expect(haversineKm(41.9028, 12.4964, 37.9838, 23.7275), closeTo(1053, 8));
      expect(haversineKm(10, 20, -30, 140), closeTo(haversineKm(-30, 140, 10, 20), 1e-9));
    });

    test('score follows 5000 * exp(-km / 150)', () {
      expect(mapGuessPoints(0), 5000);
      expect(mapGuessPoints(150), 1839);
      expect(mapGuessPoints(-20), 5000);
      expect(mapGuessPoints(20000), 0);
      var last = 5001;
      for (var km = 0.0; km <= 3000; km += 25) {
        final points = mapGuessPoints(km);
        expect(points, lessThanOrEqualTo(last));
        expect(points, inInclusiveRange(0, 5000));
        last = points;
      }
    });

    test('xp scales from the round total', () {
      expect(mapExplorerXp(25000), 100);
      expect(mapExplorerXp(0), 0);
      expect(mapExplorerXp(12500), 50);
      expect(mapExplorerXp(99999), 100);
    });
  });

  group('projection', () {
    test('projects and unprojects the same point', () {
      final projection = const MapViewport().fit(600, 400);
      final pixel = projection.project(31.78, 35.23);
      final back = projection.unproject(pixel.x, pixel.y);
      expect(back.lat, closeTo(31.78, 1e-9));
      expect(back.lon, closeTo(35.23, 1e-9));
    });

    test('keeps north up and east right inside the widget', () {
      final projection = const MapViewport().fit(600, 400);
      final rome = projection.project(41.9, 12.5);
      final ur = projection.project(31.0, 46.1);
      expect(ur.x, greaterThan(rome.x));
      expect(ur.y, greaterThan(rome.y));
      for (final pixel in [rome, ur]) {
        expect(pixel.x, inInclusiveRange(0, 600));
        expect(pixel.y, inInclusiveRange(0, 400));
      }
    });

    test('outlines are closed shapes with paired coordinates', () {
      for (final outline in mapOutlines) {
        expect(outline.coordinates.length.isEven, isTrue, reason: outline.name);
        expect(outline.length, greaterThanOrEqualTo(2), reason: outline.name);
      }
    });
  });

  group('dataset', () {
    final dataset = BiblePlaceDataset.fromJsonString(_asset());
    final raw = jsonDecode(_asset()) as Map<String, dynamic>;

    test('has a sensible size, unique ids and valid coordinates', () {
      expect(dataset.places.length, inInclusiveRange(25, 40));
      expect(raw['places'].length, dataset.places.length);
      expect(dataset.places.map((place) => place.id).toSet().length, dataset.places.length);
      for (final place in dataset.places) {
        expect(place.lat, inInclusiveRange(-90, 90), reason: place.id);
        expect(place.lon, inInclusiveRange(-180, 180), reason: place.id);
        expect(place.clue, isNotEmpty, reason: place.id);
        expect(place.passages, isNotEmpty, reason: place.id);
        expect(place.passages.length, lessThanOrEqualTo(2), reason: place.id);
        expect(place.clue.toLowerCase().contains(place.name.toLowerCase()), isFalse, reason: place.id);
        expect(place.confidence, inInclusiveRange(0, 100), reason: place.id);
      }
    });

    test('carries attribution, licence and confidence', () {
      expect(dataset.attribution, contains('OpenBible.info'));
      expect(dataset.attribution, contains('CC BY 4.0'));
      expect(dataset.licence, 'CC BY 4.0');
      expect(dataset.licenceUrl, startsWith('https://'));
      expect(dataset.source, startsWith('https://www.openbible.info'));
      expect(dataset.retrievedAt, isNotEmpty);
      expect(dataset.confidenceScale, isNotEmpty);
      for (final entry in raw['places']) {
        expect(entry['confidence'], isA<num>(), reason: entry['id']);
        expect(entry['disputed'], isA<bool>(), reason: entry['id']);
        expect(entry.containsKey('disputedNote'), isTrue, reason: entry['id']);
      }
    });

    test('flags disputed sites with a note', () {
      final disputed = dataset.places.where((place) => place.disputed).toList();
      expect(disputed.length, inInclusiveRange(4, 6));
      for (final place in disputed) {
        expect(place.disputedNote, isNotEmpty, reason: place.id);
        expect(place.disputedWarning, startsWith('Site location is disputed: '));
      }
      for (final id in ['mount-sinai', 'emmaus', 'cana', 'bethsaida', 'golgotha']) {
        expect(dataset.places.firstWhere((place) => place.id == id).disputed, isTrue);
      }
      expect(dataset.places.firstWhere((place) => place.id == 'jerusalem').disputedWarning, isNull);
    });

    test('tolerates a missing confidence or disputed field', () {
      final place = BiblePlace.fromJson({'id': 'x', 'name': 'X', 'lat': 1, 'lon': 2});
      expect(place.confidence, 0);
      expect(place.disputed, isFalse);
      expect(place.disputedNote, isNull);
      expect(place.passages, isEmpty);
      final unexplained = BiblePlace.fromJson({'id': 'y', 'name': 'Y', 'lat': 1, 'lon': 2, 'disputed': true});
      expect(unexplained.disputedWarning, 'Site location is disputed.');
    });

    test('rejects a file without attribution', () {
      final broken = Map<String, dynamic>.of(raw)..remove('attribution');
      expect(() => BiblePlaceDataset.fromJson(broken), throwsFormatException);
    });

    test('round selection is deterministic and has five distinct places', () {
      final first = selectMapRound(dataset.places, 42).map((place) => place.id).toList();
      expect(first.length, 5);
      expect(first.toSet().length, 5);
      expect(selectMapRound(dataset.places, 42).map((place) => place.id), first);
      expect(selectMapRound(dataset.places.reversed.toList(), 42).map((place) => place.id), first);
      final others = {for (var seed = 0; seed < 20; seed++) selectMapRound(dataset.places, seed).map((place) => place.id).join(',')};
      expect(others.length, greaterThan(1));
    });

    test('region options are four distinct choices including the closest region', () {
      for (final place in dataset.places) {
        final options = regionOptions(place, 3);
        expect(options.length, 4, reason: place.id);
        expect(options.map((region) => region.id).toSet().length, 4, reason: place.id);
        expect(options.map((region) => region.id), contains(nearestRegion(place).id), reason: place.id);
        expect(regionOptions(place, 3).map((region) => region.id), options.map((region) => region.id));
        final best = options.map((region) => distanceKm(region.point, place.point)).reduce((a, b) => a < b ? a : b);
        expect(distanceKm(nearestRegion(place).point, place.point), best, reason: place.id);
      }
    });

    test('a region pick scores by distance from its centre', () {
      final jerusalem = dataset.places.firstWhere((place) => place.id == 'jerusalem');
      final near = scoreRegionPick(jerusalem, mapRegions.firstWhere((region) => region.id == 'judea'));
      final far = scoreRegionPick(jerusalem, mapRegions.firstWhere((region) => region.id == 'italy'));
      expect(near.points, greaterThan(far.points));
      expect(far.points, 0);
      expect(near.pickedLabel, 'Judea');
      expect(scoreMapGuess(jerusalem, jerusalem.point).points, 5000);
    });
  });

  group('screen', () {
    Future<MemoryProgressStore> open(WidgetTester tester, {String? source, int seed = 7}) async {
      tester.view.physicalSize = const Size(420, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = MemoryProgressStore();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [progressStoreProvider.overrideWithValue(store)],
          child: MaterialApp(
            home: MapExplorerScreen(datasetLoader: () async => source ?? _asset(), seed: seed),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return store;
    }

    Future<void> tapAt(WidgetTester tester, BiblePlace place) async {
      final rect = tester.getRect(find.byKey(const Key('map-canvas')));
      final pixel = const MapViewport().fit(rect.width, rect.height).project(place.lat, place.lon);
      await tester.tapAt(rect.topLeft + Offset(pixel.x, pixel.y));
      await tester.pumpAndSettle();
    }

    Future<void> tapKey(WidgetTester tester, String key) async {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    String text(WidgetTester tester, String key) => tester.widget<Text>(find.byKey(Key(key))).data!;

    testWidgets('tapping the map locks a guess and reveals the reference and score', (tester) async {
      await open(tester);
      final place = selectMapRound(BiblePlaceDataset.fromJsonString(_asset()).places, 7).first;

      expect(find.text('Where is ${place.name}?'), findsOneWidget);
      expect(find.byKey(const Key('map-canvas')), findsOneWidget);
      expect(tester.widget<FilledButton>(find.byKey(const Key('map-lock'))).onPressed, isNull);

      await tapAt(tester, place);
      expect(text(tester, 'map-pin-status'), startsWith('Pin placed at'));
      expect(find.byKey(const Key('map-result-distance')), findsNothing);

      await tapKey(tester, 'map-lock');

      expect(text(tester, 'map-result-distance'), contains('0 km away'));
      expect(find.text('+5000 points'), findsOneWidget);
      expect(text(tester, 'map-result-passages'), contains(place.passages.first.reference));
      expect(find.byKey(const Key('map-lock')), findsNothing);
      expect(find.byKey(const Key('map-next')), findsOneWidget);
    });

    testWidgets('a far guess scores low', (tester) async {
      await open(tester);
      final rect = tester.getRect(find.byKey(const Key('map-canvas')));
      await tester.tapAt(rect.topLeft + const Offset(4, 4));
      await tester.pumpAndSettle();
      await tapKey(tester, 'map-lock');
      expect(text(tester, 'map-result-distance'), startsWith('Far off:'));
      expect(find.text('+0 points'), findsOneWidget);
    });

    testWidgets('a disputed place shows the warning on reveal', (tester) async {
      final raw = jsonDecode(_asset()) as Map<String, dynamic>;
      final disputed = (raw['places'] as List).where((entry) => entry['disputed'] == true).toList();
      raw['places'] = disputed;
      await open(tester, source: jsonEncode(raw));
      final place = selectMapRound(BiblePlaceDataset.fromJson(raw).places, 7).first;

      await tapAt(tester, place);
      await tapKey(tester, 'map-lock');

      expect(find.byKey(const Key('map-disputed')), findsOneWidget);
      expect(find.textContaining('Site location is disputed: '), findsOneWidget);
    });

    testWidgets('list mode shows four options and picking one reveals', (tester) async {
      final store = await open(tester);
      final dataset = BiblePlaceDataset.fromJsonString(_asset());
      final round = selectMapRound(dataset.places, 7);

      await tester.tap(find.text('Use a list instead'));
      await tester.pumpAndSettle();

      expect(find.text('Which of these is closest to ${round.first.name}?'), findsOneWidget);
      expect(find.byKey(const Key('map-canvas')), findsNothing);
      final options = find.byWidgetPredicate((widget) => widget.key is ValueKey<String> && (widget.key! as ValueKey<String>).value.startsWith('map-option-'));
      expect(options, findsNWidgets(4));

      final answer = nearestRegion(round.first);
      await tapKey(tester, 'map-option-${answer.id}');

      expect(text(tester, 'map-result-pick'), 'You picked ${answer.name}.');
      expect(find.byKey(const Key('map-result-passages')), findsOneWidget);
      expect(find.textContaining('points'), findsWidgets);
      expect(find.byKey(const Key('map-canvas')), findsOneWidget);

      for (var step = 1; step < 5; step++) {
        await tapKey(tester, 'map-next');
        expect(find.text('Which of these is closest to ${round[step].name}?'), findsOneWidget);
        await tapKey(tester, 'map-option-${nearestRegion(round[step]).id}');
      }
      expect(store.playLog, isEmpty);

      await tapKey(tester, 'map-next');

      expect(text(tester, 'map-summary-total'), matches(RegExp(r'^Total: \d+ of 25000$')));
      for (final place in round) {
        expect(find.byKey(Key('map-summary-${place.id}')), findsOneWidget);
      }
      expect(store.playLog.length, 1);
      expect(store.playLog.single.gameId, mapExplorerGameId);
      expect(store.playLog.single.xp, inInclusiveRange(0, 100));
    });

    testWidgets('a broken file offers a retry', (tester) async {
      await open(tester, source: '{}');
      expect(find.byKey(const Key('map-error')), findsOneWidget);
      expect(find.byKey(const Key('map-retry')), findsOneWidget);
    });
  });
}
