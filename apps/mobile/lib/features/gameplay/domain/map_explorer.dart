import 'dart:convert';
import 'dart:math';

const mapExplorerGameId = 'map-explorer';
const mapExplorerRoundSize = 5;
const mapExplorerMaxPoints = 5000;
const mapExplorerScaleKm = 150.0;
const mapExplorerMaxXp = 100;
const _earthRadiusKm = 6371.0088;

class GeoPoint {
  const GeoPoint(this.lat, this.lon);

  final double lat;
  final double lon;

  @override
  bool operator ==(Object other) => other is GeoPoint && other.lat == lat && other.lon == lon;

  @override
  int get hashCode => Object.hash(lat, lon);

  @override
  String toString() => '${lat.abs().toStringAsFixed(1)}°${lat >= 0 ? 'N' : 'S'}, ${lon.abs().toStringAsFixed(1)}°${lon >= 0 ? 'E' : 'W'}';
}

double haversineKm(double lat1, double lon1, double lat2, double lon2) {
  final phi1 = lat1 * pi / 180;
  final phi2 = lat2 * pi / 180;
  final dPhi = (lat2 - lat1) * pi / 180;
  final dLambda = (lon2 - lon1) * pi / 180;
  final a = pow(sin(dPhi / 2), 2) + cos(phi1) * cos(phi2) * pow(sin(dLambda / 2), 2);
  return 2 * _earthRadiusKm * asin(min(1.0, sqrt(a)));
}

double distanceKm(GeoPoint a, GeoPoint b) => haversineKm(a.lat, a.lon, b.lat, b.lon);

int mapGuessPoints(double km) {
  if (km.isNaN) return 0;
  return (mapExplorerMaxPoints * exp(-max(0, km) / mapExplorerScaleKm)).round().clamp(0, mapExplorerMaxPoints);
}

int mapExplorerXp(int totalPoints, {int rounds = mapExplorerRoundSize}) {
  final best = rounds * mapExplorerMaxPoints;
  if (best <= 0) return 0;
  return (totalPoints / best * mapExplorerMaxXp).round().clamp(0, mapExplorerMaxXp);
}

class PlacePassage {
  const PlacePassage({required this.reference, this.verseId});

  final String reference;
  final String? verseId;
}

class BiblePlace {
  const BiblePlace({
    required this.id,
    required this.name,
    required this.lat,
    required this.lon,
    required this.confidence,
    required this.disputed,
    required this.disputedNote,
    required this.region,
    required this.passages,
    required this.clue,
  });

  final String id;
  final String name;
  final double lat;
  final double lon;
  final int confidence;
  final bool disputed;
  final String? disputedNote;
  final String region;
  final List<PlacePassage> passages;
  final String clue;

  GeoPoint get point => GeoPoint(lat, lon);

  String get prompt => 'Where is $name?';

  String get passageLine => passages.map((passage) => passage.reference).join(', ');

  String? get disputedWarning {
    if (!disputed) return null;
    final note = disputedNote;
    return note == null || note.isEmpty ? 'Site location is disputed.' : 'Site location is disputed: $note';
  }

  factory BiblePlace.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final lat = json['lat'];
    final lon = json['lon'];
    if (id is! String || id.isEmpty || name is! String || name.isEmpty || lat is! num || lon is! num) {
      throw FormatException('Place needs id, name, lat and lon: $id');
    }
    final note = json['disputedNote'];
    final confidence = json['confidence'];
    final passages = json['passages'];
    return BiblePlace(
      id: id,
      name: name,
      lat: lat.toDouble(),
      lon: lon.toDouble(),
      confidence: confidence is num ? confidence.round().clamp(0, 100) : 0,
      disputed: json['disputed'] == true,
      disputedNote: note is String && note.isNotEmpty ? note : null,
      region: json['region'] is String ? json['region'] as String : '',
      passages: [
        if (passages is List)
          for (final passage in passages)
            if (passage is Map && passage['reference'] is String)
              PlacePassage(
                reference: passage['reference'] as String,
                verseId: passage['verseId'] is String ? passage['verseId'] as String : null,
              ),
      ],
      clue: json['clue'] is String ? json['clue'] as String : '',
    );
  }
}

class BiblePlaceDataset {
  const BiblePlaceDataset({
    required this.name,
    required this.source,
    required this.attribution,
    required this.licence,
    required this.licenceUrl,
    required this.retrievedAt,
    required this.confidenceScale,
    required this.places,
  });

  final String name;
  final String source;
  final String attribution;
  final String licence;
  final String licenceUrl;
  final String retrievedAt;
  final String confidenceScale;
  final List<BiblePlace> places;

  factory BiblePlaceDataset.fromJsonString(String source) => BiblePlaceDataset.fromJson(jsonDecode(source));

  factory BiblePlaceDataset.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) throw const FormatException('Places file must be an object');
    String field(String key) {
      final value = json[key];
      if (value is! String || value.isEmpty) throw FormatException('Places file needs $key');
      return value;
    }

    final places = json['places'];
    if (places is! List) throw const FormatException('Places file needs places');
    final seen = <String>{};
    final parsed = <BiblePlace>[];
    for (final entry in places) {
      if (entry is! Map<String, dynamic>) continue;
      final place = BiblePlace.fromJson(entry);
      if (seen.add(place.id)) parsed.add(place);
    }
    return BiblePlaceDataset(
      name: field('dataset'),
      source: field('source'),
      attribution: field('attribution'),
      licence: field('licence'),
      licenceUrl: field('licenceUrl'),
      retrievedAt: field('retrievedAt'),
      confidenceScale: field('confidenceScale'),
      places: List.unmodifiable(parsed),
    );
  }
}

List<BiblePlace> selectMapRound(List<BiblePlace> places, int seed, {int count = mapExplorerRoundSize}) {
  final pool = [...places]..sort((a, b) => a.id.compareTo(b.id));
  pool.shuffle(Random(seed));
  return pool.take(count).toList();
}

class MapGuessResult {
  const MapGuessResult({required this.place, required this.guess, required this.km, required this.points, this.pickedLabel});

  final BiblePlace place;
  final GeoPoint guess;
  final double km;
  final int points;
  final String? pickedLabel;

  bool get close => points >= mapExplorerMaxPoints ~/ 2;
}

MapGuessResult scoreMapGuess(BiblePlace place, GeoPoint guess, {String? pickedLabel}) {
  final km = distanceKm(place.point, guess);
  return MapGuessResult(place: place, guess: guess, km: km, points: mapGuessPoints(km), pickedLabel: pickedLabel);
}

String formatKm(double km) {
  final rounded = km.round();
  final digits = rounded.toString();
  final buffer = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) buffer.write(',');
    buffer.write(digits[index]);
  }
  return '$buffer km';
}

class MapRegion {
  const MapRegion(this.id, this.name, this.lat, this.lon);

  final String id;
  final String name;
  final double lat;
  final double lon;

  GeoPoint get point => GeoPoint(lat, lon);
}

const mapRegions = <MapRegion>[
  MapRegion('judea', 'Judea', 31.7, 35.2),
  MapRegion('samaria', 'Samaria', 32.25, 35.25),
  MapRegion('galilee', 'Galilee', 32.8, 35.5),
  MapRegion('egypt', 'Egypt', 30.0, 31.2),
  MapRegion('syria', 'Syria', 34.8, 36.5),
  MapRegion('asia-minor', 'Asia Minor', 38.5, 30.5),
  MapRegion('greece', 'Greece', 39.0, 22.8),
  MapRegion('italy', 'Italy', 41.5, 13.0),
  MapRegion('mesopotamia', 'Mesopotamia', 34.5, 43.0),
  MapRegion('arabia-sinai', 'Arabia and Sinai', 29.5, 34.0),
  MapRegion('islands', 'Cyprus and Crete', 35.0, 29.0),
  MapRegion('armenia', 'Armenia', 40.0, 44.0),
];

MapRegion nearestRegion(BiblePlace place) {
  return mapRegions.reduce((best, next) => distanceKm(next.point, place.point) < distanceKm(best.point, place.point) ? next : best);
}

/// Four candidate regions: the one closest to [place] plus a near, a middle and a far distractor.
List<MapRegion> regionOptions(BiblePlace place, int seed, {int count = 4}) {
  final answer = nearestRegion(place);
  final others = mapRegions.where((region) => region.id != answer.id).toList()
    ..sort((a, b) => distanceKm(a.point, place.point).compareTo(distanceKm(b.point, place.point)));
  final random = Random(seed + place.id.codeUnits.fold<int>(0, (sum, unit) => sum * 31 + unit) % 100003);
  final wanted = count - 1;
  final picks = <MapRegion>[];
  for (var band = 0; band < wanted; band++) {
    final start = band * others.length ~/ wanted;
    final end = (band + 1) * others.length ~/ wanted;
    picks.add(others[start + random.nextInt(max(1, end - start))]);
  }
  final options = [answer, ...picks]..shuffle(random);
  return options;
}

MapGuessResult scoreRegionPick(BiblePlace place, MapRegion region) {
  return scoreMapGuess(place, region.point, pickedLabel: region.name);
}

class MapViewport {
  const MapViewport({this.minLat = 24, this.maxLat = 46, this.minLon = 5, this.maxLon = 52});

  final double minLat;
  final double maxLat;
  final double minLon;
  final double maxLon;

  double get centerLat => (minLat + maxLat) / 2;
  double get centerLon => (minLon + maxLon) / 2;

  MapProjection fit(double width, double height) {
    final lonScale = cos(centerLat * pi / 180);
    final pixelsPerLat = min(width / ((maxLon - minLon) * lonScale), height / (maxLat - minLat));
    return MapProjection(
      width: width,
      height: height,
      centerLat: centerLat,
      centerLon: centerLon,
      pixelsPerLat: pixelsPerLat,
      pixelsPerLon: pixelsPerLat * lonScale,
    );
  }
}

class MapPixel {
  const MapPixel(this.x, this.y);

  final double x;
  final double y;
}

class MapProjection {
  const MapProjection({
    required this.width,
    required this.height,
    required this.centerLat,
    required this.centerLon,
    required this.pixelsPerLat,
    required this.pixelsPerLon,
  });

  final double width;
  final double height;
  final double centerLat;
  final double centerLon;
  final double pixelsPerLat;
  final double pixelsPerLon;

  MapPixel project(double lat, double lon) {
    return MapPixel(width / 2 + (lon - centerLon) * pixelsPerLon, height / 2 - (lat - centerLat) * pixelsPerLat);
  }

  GeoPoint unproject(double x, double y) {
    return GeoPoint(centerLat - (y - height / 2) / pixelsPerLat, centerLon + (x - width / 2) / pixelsPerLon);
  }

  double get minLat => unproject(0, height).lat;
  double get maxLat => unproject(0, 0).lat;
  double get minLon => unproject(0, 0).lon;
  double get maxLon => unproject(width, 0).lon;
}

enum OutlineKind { sea, island, river }

class MapOutline {
  const MapOutline(this.kind, this.name, this.coordinates);

  final OutlineKind kind;
  final String name;

  /// Alternating longitude and latitude values.
  final List<double> coordinates;

  int get length => coordinates.length ~/ 2;

  GeoPoint pointAt(int index) => GeoPoint(coordinates[index * 2 + 1], coordinates[index * 2]);
}

const mapOutlines = <MapOutline>[
  MapOutline(OutlineKind.sea, 'Mediterranean Sea', [
    3.0, 43.2, 4.5, 43.4, 6.0, 43.1, 7.4, 43.7, 8.8, 44.4, 9.9, 44.1, 10.5, 43.0, 11.2, 42.2,
    12.3, 41.7, 13.5, 41.2, 14.3, 40.8, 15.6, 40.0, 16.0, 39.0, 16.6, 38.2, 16.0, 37.9, 16.5, 38.4,
    17.1, 39.0, 16.6, 39.6, 17.2, 40.4, 18.5, 40.1, 17.0, 41.0, 16.0, 41.9, 14.2, 42.4, 13.6, 43.5,
    12.5, 44.1, 12.3, 45.2, 13.7, 45.7, 13.6, 45.0, 14.4, 45.3, 15.2, 44.2, 16.5, 43.5, 17.8, 42.8,
    18.5, 42.4, 19.4, 41.9, 19.5, 40.5, 20.0, 39.7, 20.5, 39.0, 21.0, 38.3, 21.2, 37.5, 21.7, 36.8,
    22.5, 36.4, 23.1, 36.5, 22.8, 37.0, 23.3, 37.6, 23.9, 37.7, 24.0, 38.3, 23.4, 38.5, 23.6, 39.0,
    22.9, 39.3, 22.6, 40.0, 23.5, 40.2, 24.0, 40.0, 23.9, 40.7, 24.5, 40.9, 25.5, 40.9, 26.2, 40.6,
    26.2, 40.0, 26.1, 39.5, 26.6, 39.0, 26.8, 38.3, 27.2, 38.0, 27.3, 37.5, 27.5, 37.0, 28.3, 36.8,
    29.1, 36.5, 30.0, 36.2, 30.6, 36.8, 31.5, 36.6, 32.5, 36.1, 33.5, 36.2, 34.6, 36.8, 35.7, 36.6,
    36.2, 36.9, 36.1, 36.2, 35.9, 35.9, 35.8, 35.4, 35.9, 34.7, 35.8, 34.1, 35.5, 33.6, 35.2, 33.0,
    34.9, 32.5, 34.6, 31.9, 34.4, 31.4, 34.2, 31.3, 33.0, 31.1, 32.3, 31.3, 31.0, 31.6, 30.0, 31.4,
    29.0, 30.9, 27.0, 31.4, 25.0, 31.6, 24.0, 32.0, 23.0, 32.5, 21.9, 32.9, 20.2, 32.0, 19.0, 30.3,
    17.5, 30.3, 16.0, 31.2, 15.3, 32.2, 13.5, 32.8, 12.0, 32.8, 10.1, 34.0, 10.8, 34.7, 10.6, 35.8,
    11.1, 37.0, 10.2, 37.3, 9.0, 37.2, 8.0, 36.9, 5.5, 36.8, 3.0, 36.8,
  ]),
  MapOutline(OutlineKind.sea, 'Black Sea', [
    29.1, 41.2, 28.0, 42.0, 28.6, 43.2, 28.0, 44.2, 29.7, 45.2, 30.5, 46.0, 31.0, 46.6, 32.0, 46.2,
    33.5, 46.0, 33.6, 45.2, 32.5, 45.3, 33.5, 44.5, 34.5, 44.7, 35.4, 45.1, 36.5, 45.3, 37.5, 44.7,
    38.5, 44.3, 39.7, 43.4, 41.5, 42.5, 41.7, 41.6, 41.0, 41.0, 39.7, 41.0, 38.4, 40.9, 37.0, 41.2,
    36.0, 41.7, 35.0, 42.0, 34.0, 41.9, 33.0, 42.0, 32.0, 41.8, 31.0, 41.1, 30.0, 41.2,
  ]),
  MapOutline(OutlineKind.sea, 'Red Sea', [
    32.55, 30.0, 32.4, 29.6, 32.6, 28.8, 33.1, 28.0, 33.7, 27.2, 34.0, 26.6, 34.9, 25.1, 35.5, 23.9,
    36.5, 22.5, 37.2, 21.0, 37.3, 19.5, 38.5, 18.0, 39.5, 16.0, 42.5, 16.5, 42.6, 16.9, 41.0, 19.5,
    39.2, 21.5, 38.1, 24.0, 36.8, 25.8, 35.5, 27.6, 35.0, 28.3, 34.95, 29.5, 34.7, 28.8, 34.6, 28.1,
    34.25, 27.75, 33.9, 28.1, 33.4, 28.6, 32.9, 29.4, 32.65, 29.9,
  ]),
  MapOutline(OutlineKind.sea, 'Persian Gulf', [
    48.0, 30.0, 48.0, 29.4, 48.5, 28.5, 49.8, 27.0, 50.5, 26.0, 51.5, 25.0, 51.6, 24.2, 52.5, 24.2,
    54.0, 24.2, 55.5, 25.3, 56.3, 26.5, 55.0, 26.6, 54.0, 26.7, 52.5, 27.5, 51.0, 28.5, 50.2, 29.7,
    49.5, 30.2, 48.8, 30.2,
  ]),
  MapOutline(OutlineKind.sea, 'Caspian Sea', [
    51.0, 47.0, 49.0, 46.4, 47.3, 45.5, 47.1, 44.3, 47.6, 43.0, 48.3, 42.1, 49.2, 41.0, 49.9, 40.4,
    50.3, 40.2, 50.0, 39.0, 49.2, 38.4, 49.0, 37.5, 50.0, 37.2, 51.5, 36.7, 53.0, 36.9, 54.0, 37.3,
    53.9, 39.0, 53.0, 40.0, 52.9, 41.0, 53.0, 42.5, 51.5, 43.5, 50.5, 44.5, 51.0, 46.0,
  ]),
  MapOutline(OutlineKind.sea, 'Dead Sea', [
    35.52, 31.76, 35.55, 31.55, 35.48, 31.25, 35.4, 31.05, 35.35, 31.2, 35.43, 31.5, 35.48, 31.75,
  ]),
  MapOutline(OutlineKind.sea, 'Sea of Galilee', [
    35.55, 32.88, 35.64, 32.8, 35.58, 32.7, 35.52, 32.7, 35.5, 32.8,
  ]),
  MapOutline(OutlineKind.island, 'Sicily', [
    12.4, 38.1, 13.4, 38.2, 15.6, 38.2, 15.1, 37.3, 15.1, 36.7, 14.5, 36.8, 12.6, 37.6,
  ]),
  MapOutline(OutlineKind.island, 'Sardinia', [
    8.2, 41.0, 9.7, 41.1, 9.6, 39.2, 8.5, 39.0, 8.4, 40.5,
  ]),
  MapOutline(OutlineKind.island, 'Corsica', [
    8.6, 42.0, 9.4, 43.0, 9.5, 41.4,
  ]),
  MapOutline(OutlineKind.island, 'Crete', [
    23.5, 35.5, 24.5, 35.4, 26.3, 35.2, 26.2, 35.0, 24.5, 34.9, 23.6, 35.2,
  ]),
  MapOutline(OutlineKind.island, 'Cyprus', [
    32.3, 35.0, 33.0, 34.6, 34.0, 34.9, 34.6, 35.7, 33.9, 35.4, 33.0, 35.3, 32.4, 35.4,
  ]),
  MapOutline(OutlineKind.river, 'Nile', [
    32.9, 22.0, 32.9, 24.1, 32.65, 25.7, 32.8, 26.2, 31.2, 27.2, 31.1, 29.1, 31.25, 30.05, 30.4, 31.45,
  ]),
  MapOutline(OutlineKind.river, 'Nile (Damietta branch)', [31.25, 30.05, 31.8, 31.45]),
  MapOutline(OutlineKind.river, 'Tigris', [
    41.0, 38.1, 41.2, 37.4, 42.2, 37.3, 42.6, 36.9, 43.15, 36.35, 43.5, 35.5, 43.9, 34.2, 44.4, 33.3,
    45.8, 32.5, 47.1, 31.85, 47.4, 31.0, 48.0, 30.0,
  ]),
  MapOutline(OutlineKind.river, 'Euphrates', [
    38.7, 38.8, 38.5, 37.5, 38.0, 36.8, 39.0, 35.95, 40.1, 35.3, 40.9, 34.5, 42.4, 34.1, 43.3, 33.4,
    43.8, 33.35, 44.4, 32.5, 45.3, 31.3, 46.2, 31.05, 47.4, 31.0,
  ]),
  MapOutline(OutlineKind.river, 'Jordan', [
    35.65, 33.25, 35.58, 32.88, 35.57, 32.7, 35.55, 32.3, 35.55, 32.0, 35.52, 31.76,
  ]),
];
