import 'package:bible_games/features/gameplay/domain/word_search.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const words = ['ADAM', 'EVE', 'CAIN', 'ABEL', 'SETH', 'ENOCH'];

  test('every word sits where its placement says, and the rest is filled', () {
    for (final level in ['easy', 'medium', 'hard']) {
      final grid = generateWordGrid(words: words, size: 10, directions: level, seed: 3);
      expect(grid.rows.length, 10);
      expect(grid.rows.every((row) => row.length == 10 && RegExp(r'^[A-Z]+$').hasMatch(row)), isTrue);
      expect(grid.placements.map((placement) => placement.word), words);
      for (final placement in grid.placements) {
        final spelled = [for (final (row, column) in placement.cells) grid.letter(row, column)].join();
        expect(spelled, placement.word, reason: '$level ${placement.word}');
      }
    }
  });

  test('the same seed gives the same grid and a different seed gives another', () {
    final first = generateWordGrid(words: words, size: 10, directions: 'medium', seed: 11);
    final again = generateWordGrid(words: words, size: 10, directions: 'medium', seed: 11);
    final other = generateWordGrid(words: words, size: 10, directions: 'medium', seed: 12);
    expect(first.rows, again.rows);
    expect(first.rows, isNot(other.rows));
  });

  test('easy runs right and down only, medium adds forward diagonals, hard adds reverses', () {
    for (var seed = 1; seed <= 8; seed++) {
      final easy = generateWordGrid(words: words, size: 10, directions: 'easy', seed: seed);
      expect(easy.placements.every((placement) => placement.dRow >= 0 && placement.dColumn >= 0 && placement.dRow + placement.dColumn == 1), isTrue);
      final medium = generateWordGrid(words: words, size: 10, directions: 'medium', seed: seed);
      expect(medium.placements.every((placement) => placement.dColumn == 1 || (placement.dColumn == 0 && placement.dRow == 1)), isTrue);
    }
    final directions = <(int, int)>{};
    for (var seed = 1; seed <= 30; seed++) {
      for (final placement in generateWordGrid(words: words, size: 12, directions: 'hard', seed: seed).placements) {
        directions.add((placement.dRow, placement.dColumn));
      }
    }
    expect(directions.length, 8);
    expect(wordSearchDirections('easy').length, 2);
    expect(wordSearchDirections('medium').length, 4);
    expect(wordSearchDirections('hard').length, 8);
  });

  test('a word is never in the grid twice, even a name that reads both ways', () {
    for (var seed = 1; seed <= 12; seed++) {
      final grid = generateWordGrid(words: ['EVE', 'ADAM', 'SETH'], size: 8, directions: 'hard', seed: seed);
      for (final word in ['EVE', 'ADAM', 'SETH']) {
        var found = 0;
        for (var row = 0; row < grid.size; row++) {
          for (var column = 0; column < grid.size; column++) {
            for (final (dRow, dColumn) in wordSearchDirections('hard')) {
              final line = gridLine(row, column, row + dRow * (word.length - 1), column + dColumn * (word.length - 1));
              if (line == null || line.any((cell) => cell.$1 < 0 || cell.$2 < 0 || cell.$1 >= 8 || cell.$2 >= 8)) continue;
              if (wordOnLine(grid, line, [word]) == word) found++;
            }
          }
        }
        expect(found, 2, reason: 'seed $seed $word: one line, read once from each end');
      }
    }
  });

  test('a line is straight or it is nothing', () {
    expect(gridLine(0, 0, 0, 3), [(0, 0), (0, 1), (0, 2), (0, 3)]);
    expect(gridLine(3, 3, 1, 1), [(3, 3), (2, 2), (1, 1)]);
    expect(gridLine(0, 0, 1, 2), isNull);
    expect(gridLine(2, 2, 2, 2), [(2, 2)]);
  });

  test('a drag in either direction names the word', () {
    final grid = generateWordGrid(words: words, size: 10, directions: 'hard', seed: 5);
    final adam = grid.placementOf('ADAM')!;
    final cells = adam.cells;
    final forward = gridLine(cells.first.$1, cells.first.$2, cells.last.$1, cells.last.$2)!;
    final backward = gridLine(cells.last.$1, cells.last.$2, cells.first.$1, cells.first.$2)!;
    expect(wordOnLine(grid, forward, words), 'ADAM');
    expect(wordOnLine(grid, backward, words), 'ADAM');
    expect(wordOnLine(grid, forward.sublist(0, 2), words), isNull);
  });

  test('a word longer than the grid is refused', () {
    expect(() => generateWordGrid(words: ['NEBUCHADNEZZAR'], size: 8, directions: 'easy', seed: 1), throwsArgumentError);
  });

  test('a placement describes where it starts and which way it runs', () {
    const placement = WordPlacement(word: 'CAIN', row: 2, column: 4, dRow: -1, dColumn: 1);
    expect(placement.describe, 'row 3, column 5, going up and right');
  });
}
