import 'dart:math';

import 'local_round.dart';

/// Bible Word Search. The pack gives a word list, a size and a direction level.
/// The grid is generated here, from the round seed, so the same seed deals the same grid.
class WordPlacement {
  const WordPlacement({
    required this.word,
    required this.row,
    required this.column,
    required this.dRow,
    required this.dColumn,
  });

  final String word;
  final int row;
  final int column;
  final int dRow;
  final int dColumn;

  List<(int, int)> get cells => [
    for (var step = 0; step < word.length; step++) (row + dRow * step, column + dColumn * step),
  ];

  String get describe {
    final heading = switch ((dRow, dColumn)) {
      (0, 1) => 'right',
      (0, -1) => 'left',
      (1, 0) => 'down',
      (-1, 0) => 'up',
      (1, 1) => 'down and right',
      (-1, 1) => 'up and right',
      (1, -1) => 'down and left',
      _ => 'up and left',
    };
    return 'row ${row + 1}, column ${column + 1}, going $heading';
  }
}

class WordGrid {
  const WordGrid({required this.size, required this.rows, required this.placements});

  final int size;
  final List<String> rows;
  final List<WordPlacement> placements;

  String letter(int row, int column) => rows[row][column];

  WordPlacement? placementOf(String word) {
    for (final placement in placements) {
      if (placement.word == word) return placement;
    }
    return null;
  }
}

const _right = (0, 1);
const _down = (1, 0);
const _downRight = (1, 1);
const _upRight = (-1, 1);

const _allDirections = <(int, int)>[
  _right,
  _down,
  _downRight,
  _upRight,
  (0, -1),
  (-1, 0),
  (-1, -1),
  (1, -1),
];

/// `easy` runs right and down. `medium` adds the two forward diagonals. `hard` adds every reverse.
List<(int, int)> wordSearchDirections(String level) {
  return switch (level) {
    'easy' => const [_right, _down],
    'medium' => const [_right, _down, _downRight, _upRight],
    _ => _allDirections,
  };
}

const _letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';

/// Places every word, then fills the rest at random. Each word is in the grid exactly once.
WordGrid generateWordGrid({
  required List<String> words,
  required int size,
  required String directions,
  required int seed,
}) {
  final upper = [for (final word in words) word.toUpperCase()];
  if (upper.any((word) => word.length > size)) throw ArgumentError('A word is longer than the grid');
  final allowed = wordSearchDirections(directions);
  final longestFirst = [...upper]..sort((a, b) => b.length.compareTo(a.length));
  for (var attempt = 0; attempt < 400; attempt++) {
    final random = Random(seed * 7919 + attempt);
    final cells = List.generate(size, (_) => List.filled(size, ''));
    final placed = <String, WordPlacement>{};
    var failed = false;
    for (final word in longestFirst) {
      final spot = _place(cells, word, allowed, random);
      if (spot == null) {
        failed = true;
        break;
      }
      placed[word] = spot;
    }
    if (failed) continue;
    for (var fill = 0; fill < 40; fill++) {
      final rows = _fill(cells, random);
      if (upper.every((word) => _occurrences(rows, word) == 1)) {
        return WordGrid(size: size, rows: rows, placements: [for (final word in upper) placed[word]!]);
      }
    }
  }
  throw StateError('No grid fits ${words.join(', ')} in $size by $size');
}

WordPlacement? _place(List<List<String>> cells, String word, List<(int, int)> allowed, Random random) {
  final size = cells.length;
  for (var attempt = 0; attempt < 300; attempt++) {
    final (dRow, dColumn) = allowed[random.nextInt(allowed.length)];
    final row = random.nextInt(size);
    final column = random.nextInt(size);
    final endRow = row + dRow * (word.length - 1);
    final endColumn = column + dColumn * (word.length - 1);
    if (endRow < 0 || endRow >= size || endColumn < 0 || endColumn >= size) continue;
    var fits = true;
    for (var step = 0; step < word.length; step++) {
      final held = cells[row + dRow * step][column + dColumn * step];
      if (held.isNotEmpty && held != word[step]) {
        fits = false;
        break;
      }
    }
    if (!fits) continue;
    for (var step = 0; step < word.length; step++) {
      cells[row + dRow * step][column + dColumn * step] = word[step];
    }
    return WordPlacement(word: word, row: row, column: column, dRow: dRow, dColumn: dColumn);
  }
  return null;
}

List<String> _fill(List<List<String>> cells, Random random) {
  return [
    for (final row in cells) [for (final cell in row) cell.isEmpty ? _letters[random.nextInt(_letters.length)] : cell].join(),
  ];
}

/// Counts lines that spell [word] in any of the eight directions. A line read both ways counts once.
int _occurrences(List<String> rows, String word) {
  final size = rows.length;
  final lines = <String>{};
  for (var row = 0; row < size; row++) {
    for (var column = 0; column < size; column++) {
      for (final (dRow, dColumn) in _allDirections) {
        final endRow = row + dRow * (word.length - 1);
        final endColumn = column + dColumn * (word.length - 1);
        if (endRow < 0 || endRow >= size || endColumn < 0 || endColumn >= size) continue;
        var match = true;
        for (var step = 0; step < word.length; step++) {
          if (rows[row + dRow * step][column + dColumn * step] != word[step]) {
            match = false;
            break;
          }
        }
        if (!match) continue;
        final first = row * size + column;
        final last = endRow * size + endColumn;
        lines.add('${min(first, last)}-${max(first, last)}');
      }
    }
  }
  return lines.length;
}

/// The cells on the straight line from one cell to another, or null when they are not in line.
List<(int, int)>? gridLine(int fromRow, int fromColumn, int toRow, int toColumn) {
  final dRow = toRow - fromRow;
  final dColumn = toColumn - fromColumn;
  if (dRow != 0 && dColumn != 0 && dRow.abs() != dColumn.abs()) return null;
  final steps = max(dRow.abs(), dColumn.abs());
  return [for (var step = 0; step <= steps; step++) (fromRow + dRow.sign * step, fromColumn + dColumn.sign * step)];
}

/// The target spelled by [line], read forwards or backwards, or null.
String? wordOnLine(WordGrid grid, List<(int, int)> line, Iterable<String> targets) {
  final forward = [for (final (row, column) in line) grid.letter(row, column)].join();
  final backward = forward.split('').reversed.join();
  for (final target in targets) {
    if (target == forward || target == backward) return target;
  }
  return null;
}

final _memo = <String, WordGrid>{};

/// The grid for one pack item in one round. The same item and seed give the same grid.
WordGrid wordGridFor({
  required String itemId,
  required List<String> words,
  required int size,
  required String directions,
  required int seed,
}) {
  final key = '$itemId|$seed|$size|$directions|${words.join(',')}';
  return _memo.putIfAbsent(
    key,
    () => generateWordGrid(words: words, size: size, directions: directions, seed: seed + _stable(itemId)),
  );
}

int _stable(String text) {
  var hash = 17;
  for (final unit in text.codeUnits) {
    hash = (hash * 31 + unit) & 0xFFFFF;
  }
  return hash;
}

/// The grid for a word search item in the round with [seed].
WordGrid gridOfItem(LocalItem item, int seed) {
  return wordGridFor(
    itemId: item.id,
    words: [for (final word in item.raw['words'] as List<Object?>) word as String],
    size: item.raw['size'] as int? ?? 10,
    directions: item.raw['directions'] as String? ?? 'easy',
    seed: seed,
  );
}
