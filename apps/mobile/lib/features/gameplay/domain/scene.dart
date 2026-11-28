import 'local_round.dart';

/// A tap target on a drawn scene. [x] and [y] are fractions of the picture, from its top left.
class SceneHotspot {
  const SceneHotspot({
    required this.id,
    required this.label,
    required this.x,
    required this.y,
    required this.clue,
    required this.fromVerse,
    this.reference = '',
    this.requires,
    this.gives,
    this.lockedText = '',
  });

  final String id;
  final String label;
  final double x;
  final double y;
  final String clue;

  /// False for scenery the verse does not mention.
  final bool fromVerse;
  final String reference;
  final String? requires;
  final String? gives;
  final String lockedText;
}

class SceneData {
  const SceneData({required this.hotspots, required this.inventory, required this.need});

  final List<SceneHotspot> hotspots;
  final Map<String, String> inventory;

  /// Hotspots to open before the question of the item unlocks.
  final List<String> need;

  SceneHotspot? spot(String id) {
    for (final spot in hotspots) {
      if (spot.id == id) return spot;
    }
    return null;
  }

  bool unlocked(Iterable<String> inspected) => need.every(inspected.contains);

  int remaining(Iterable<String> inspected) => need.where((id) => !inspected.contains(id)).length;
}

SceneData? sceneOf(LocalItem item) {
  final raw = item.raw['scene'];
  if (raw is! Map) return null;
  final spots = <SceneHotspot>[];
  for (final entry in raw['hotspots'] as List<Object?>? ?? const []) {
    if (entry is! Map) continue;
    final evidence = entry['evidence'];
    spots.add(
      SceneHotspot(
        id: entry['id'] as String,
        label: entry['label'] as String,
        x: (entry['x'] as num).toDouble(),
        y: (entry['y'] as num).toDouble(),
        clue: entry['clue'] as String,
        fromVerse: entry['source'] == 'verse',
        reference: evidence is Map ? evidence['reference'] as String? ?? '' : '',
        requires: entry['requires'] as String?,
        gives: entry['gives'] as String?,
        lockedText: entry['lockedText'] as String? ?? '',
      ),
    );
  }
  final inventory = <String, String>{};
  for (final entry in raw['inventory'] as List<Object?>? ?? const []) {
    if (entry is Map) inventory[entry['id'] as String] = entry['label'] as String;
  }
  return SceneData(
    hotspots: spots,
    inventory: inventory,
    need: [for (final id in raw['need'] as List<Object?>? ?? const []) id as String],
  );
}

/// Whether the player holds what the hotspot asks for.
bool hotspotOpens(SceneHotspot spot, Iterable<String> held) => spot.requires == null || held.contains(spot.requires);
