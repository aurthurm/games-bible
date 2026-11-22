import 'dart:convert';
import 'dart:math';

/// Bible Connections practice scoring.
///
/// Four named groups are on screen. Four words that match a group score 100
/// practice XP. Four words that do not match score 0 and return to the bank.
/// A miss does not block a later correct group. The same group does not grant
/// XP twice. There are no pictures.
const connectionsXpCorrect = 100;
const connectionsRoundSize = 2;
const connectionsGameId = 'bible-connections';

enum ConnectionsPhase { idle, playing, complete }

enum ConnectionsHome { none, playing, complete }

class ConnectionEvidence {
  const ConnectionEvidence({required this.reference, required this.verseId, required this.text});

  final String reference;
  final String verseId;
  final String text;
}

class ConnectionGroup {
  const ConnectionGroup({
    required this.id,
    required this.label,
    required this.words,
    required this.evidence,
  });

  final String id;
  final String label;
  final List<String> words;
  final List<ConnectionEvidence> evidence;

  bool matches(Iterable<String> placed) {
    final got = placed.toSet();
    return got.length == words.length && got.containsAll(words);
  }
}

class ConnectionBoard {
  const ConnectionBoard({
    required this.id,
    required this.title,
    required this.groups,
    required this.withdrawn,
    this.withdrawnReason,
  });

  final String id;
  final String title;
  final List<ConnectionGroup> groups;
  final bool withdrawn;
  final String? withdrawnReason;

  List<String> get words => [for (final group in groups) ...group.words];

  ConnectionGroup? groupById(String id) {
    for (final group in groups) {
      if (group.id == id) return group;
    }
    return null;
  }
}

class ConnectionsPack {
  const ConnectionsPack({
    required this.packId,
    required this.editionLabel,
    required this.rightsStatus,
    required this.practiceOnly,
    required this.independentReview,
    required this.explicitCategories,
    required this.xpCorrect,
    required this.items,
  });

  final String packId;
  final String editionLabel;
  final String rightsStatus;
  final bool practiceOnly;
  final bool independentReview;
  final bool explicitCategories;
  final int xpCorrect;
  final List<ConnectionBoard> items;

  ConnectionBoard? tryById(String id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  static ConnectionsPack fromJsonString(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Connections pack root must be an object');
    }
    return ConnectionsPack.fromJson(decoded);
  }

  factory ConnectionsPack.fromJson(Map<String, Object?> json) {
    final scoring = json['scoring'];
    if (scoring is! Map<String, Object?>) {
      throw const FormatException('scoring must be an object');
    }
    final correct = scoring['correct'] as int;
    if (correct < 0 || scoring['incorrect'] != 0) {
      throw const FormatException('Connections scoring must not award negative XP');
    }
    final seen = <String>{};
    final items = <ConnectionBoard>[];
    for (final entry in json['items'] as List<Object?>) {
      if (entry is! Map<String, Object?>) {
        throw const FormatException('Each connections board must be an object');
      }
      final board = _board(entry);
      if (!seen.add(board.id)) throw FormatException('Duplicate connections board ${board.id}');
      items.add(board);
    }
    return ConnectionsPack(
      packId: json['packId'] as String,
      editionLabel: json['editionLabel'] as String,
      rightsStatus: json['rightsStatus'] as String,
      practiceOnly: json['practiceOnly'] as bool,
      independentReview: json['independentReview'] as bool,
      explicitCategories: json['explicitCategories'] as bool,
      xpCorrect: correct,
      items: items,
    );
  }
}

List<ConnectionBoard> activeBoards(ConnectionsPack pack) {
  return [for (final board in pack.items) if (!board.withdrawn) board];
}

List<ConnectionBoard> connectionsSessionForSeed(ConnectionsPack pack, int seed) {
  final active = activeBoards(pack);
  if (active.length < connectionsRoundSize) {
    throw StateError('Bible Connections needs at least $connectionsRoundSize active boards');
  }
  final start = seed.abs() % active.length;
  return [for (var offset = 0; offset < connectionsRoundSize; offset++) active[(start + offset) % active.length]];
}

/// Bank order is deterministic and is not the four groups in pack order.
List<String> shuffledWords(ConnectionBoard board, int seed) {
  final words = [...board.words];
  final random = Random(seed);
  for (var index = words.length - 1; index > 0; index--) {
    final swap = random.nextInt(index + 1);
    final current = words[index];
    words[index] = words[swap];
    words[swap] = current;
  }
  if (_sameOrder(words, board.words)) {
    final first = words.removeAt(0);
    words.add(first);
  }
  return words;
}

int xpForConnections({required bool correct}) => correct ? connectionsXpCorrect : 0;

ConnectionsHome connectionsHomeFrom(String? raw) {
  if (raw == null || raw.isEmpty) return ConnectionsHome.none;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) return ConnectionsHome.none;
    return switch (decoded['phase']) {
      'playing' => ConnectionsHome.playing,
      'complete' => ConnectionsHome.complete,
      _ => ConnectionsHome.none,
    };
  } catch (_) {
    return ConnectionsHome.none;
  }
}

bool _sameOrder(List<String> left, List<String> right) {
  if (left.length != right.length) return false;
  for (var index = 0; index < left.length; index++) {
    if (left[index] != right[index]) return false;
  }
  return true;
}

ConnectionBoard _board(Map<String, Object?> json) {
  final groups = <ConnectionGroup>[];
  final seenWords = <String>{};
  final seenGroups = <String>{};
  for (final entry in json['groups'] as List<Object?>) {
    if (entry is! Map<String, Object?>) {
      throw const FormatException('A connections group must be an object');
    }
    final group = _group(entry);
    if (!seenGroups.add(group.id)) throw FormatException('Duplicate group ${group.id}');
    for (final word in group.words) {
      if (!seenWords.add(word)) throw FormatException('$word is in more than one group');
    }
    groups.add(group);
  }
  if (groups.length != 4) throw const FormatException('A board needs four groups');
  return ConnectionBoard(
    id: json['id'] as String,
    title: json['title'] as String,
    groups: groups,
    withdrawn: json['withdrawn'] as bool,
    withdrawnReason: json['withdrawnReason'] as String?,
  );
}

ConnectionGroup _group(Map<String, Object?> json) {
  final words = [for (final word in json['words'] as List<Object?>) word as String];
  if (words.length != 4 || words.toSet().length != 4) {
    throw const FormatException('A group needs four different words');
  }
  final evidence = <ConnectionEvidence>[];
  for (final entry in json['evidence'] as List<Object?>) {
    if (entry is! Map<String, Object?>) {
      throw const FormatException('Connections evidence must be an object');
    }
    evidence.add(
      ConnectionEvidence(
        reference: entry['reference'] as String,
        verseId: entry['verseId'] as String,
        text: entry['text'] as String,
      ),
    );
  }
  if (evidence.isEmpty) throw const FormatException('A group needs evidence');
  return ConnectionGroup(id: json['id'] as String, label: json['label'] as String, words: words, evidence: evidence);
}
