import 'dart:convert';

import 'connections.dart';

/// The daily Connections board: sixteen shuffled words, four hidden groups, four mistakes.
///
/// Groups keep the pack order, easiest first, and map to 🟨 🟩 🟦 🟪 in the share grid.
/// The replay and the grid match services/api/src/daily.ts so the phone and the server agree.
const dailyConnectionsGameId = 'daily-connections';
const dailyMaxMistakes = 4;
const dailyConnectionsXp = 100;

const _colours = ['🟨', '🟩', '🟦', '🟪'];

class DailyBoardGroup {
  const DailyBoardGroup({required this.label, required this.words, this.reference, this.text});

  final String label;
  final List<String> words;
  final String? reference;
  final String? text;
}

class DailyBoard {
  const DailyBoard({required this.id, required this.title, required this.words, required this.groups});

  final String id;
  final String title;
  final List<String> words;
  final List<DailyBoardGroup> groups;

  int groupOf(String word) {
    final key = _key(word);
    for (var index = 0; index < groups.length; index++) {
      if (groups[index].words.any((entry) => _key(entry) == key)) return index;
    }
    return -1;
  }
}

/// The board the server dealt, with the labels and words taken from the local pack.
/// Null when the pack does not hold that board or its words differ from the server's.
DailyBoard? boardFromPack(ConnectionsPack pack, {required String id, required List<String> words}) {
  final board = pack.tryById(id);
  if (board == null || board.withdrawn) return null;
  final own = {for (final word in board.words) _key(word)};
  if (words.length != own.length || words.any((word) => !own.contains(_key(word)))) return null;
  return _fromBoard(board, words);
}

/// The offline board for a date. The same date deals the same board on this phone.
DailyBoard? localDailyBoard(ConnectionsPack pack, String date, int seed) {
  final active = activeBoards(pack);
  if (active.isEmpty) return null;
  final board = active[seed.abs() % active.length];
  return _fromBoard(board, shuffledWords(board, seed));
}

DailyBoard _fromBoard(ConnectionBoard board, List<String> words) {
  return DailyBoard(
    id: board.id,
    title: board.title,
    words: words,
    groups: [
      for (final group in board.groups)
        DailyBoardGroup(
          label: group.label,
          words: group.words,
          reference: group.evidence.isEmpty ? null : group.evidence.first.reference,
          text: group.evidence.isEmpty ? null : group.evidence.first.text,
        ),
    ],
  );
}

class DailyReplay {
  const DailyReplay({
    required this.guesses,
    required this.rows,
    required this.solved,
    required this.mistakes,
    required this.oneAway,
  });

  static const empty = DailyReplay(guesses: [], rows: [], solved: [], mistakes: 0, oneAway: []);

  final List<List<String>> guesses;
  final List<List<int>> rows;
  final List<int> solved;
  final int mistakes;
  final List<bool> oneAway;

  bool get completed => solved.length == 4;
  bool get failed => mistakes >= dailyMaxMistakes;
  bool get finished => completed || failed;
  bool get lastWasOneAway => oneAway.isNotEmpty && oneAway.last;
}

enum GuessProblem { finished, notFour, repeatedWord, unknownWord, alreadyTried, solvedGroup }

class GuessResult {
  const GuessResult({this.replay, this.problem});

  final DailyReplay? replay;
  final GuessProblem? problem;
}

/// Adds one four-word guess. A guess the server would refuse comes back as a [GuessProblem].
GuessResult guessWords(DailyBoard board, DailyReplay replay, List<String> guess) {
  if (replay.finished) return const GuessResult(problem: GuessProblem.finished);
  if (guess.length != 4) return const GuessResult(problem: GuessProblem.notFour);
  final keys = guess.map(_key).toList();
  if (keys.toSet().length != 4) return const GuessResult(problem: GuessProblem.repeatedWord);
  final groups = guess.map(board.groupOf).toList();
  if (groups.any((group) => group < 0)) return const GuessResult(problem: GuessProblem.unknownWord);
  final tried = ([...keys]..sort()).join('|');
  for (final earlier in replay.guesses) {
    if (([...earlier.map(_key)]..sort()).join('|') == tried) return const GuessResult(problem: GuessProblem.alreadyTried);
  }
  if (groups.any(replay.solved.contains)) return const GuessResult(problem: GuessProblem.solvedGroup);
  final counts = <int, int>{};
  for (final group in groups) {
    counts[group] = (counts[group] ?? 0) + 1;
  }
  final best = counts.values.reduce((a, b) => a > b ? a : b);
  return GuessResult(
    replay: DailyReplay(
      guesses: [...replay.guesses, guess],
      rows: [...replay.rows, groups],
      solved: best == 4 ? [...replay.solved, groups.first] : replay.solved,
      mistakes: best == 4 ? replay.mistakes : replay.mistakes + 1,
      oneAway: [...replay.oneAway, best == 3],
    ),
  );
}

/// Replays saved guesses. Anything the board refuses ends the replay at that point.
DailyReplay replayFrom(DailyBoard board, Iterable<List<String>> guesses) {
  var replay = DailyReplay.empty;
  for (final guess in guesses) {
    final next = guessWords(board, replay, guess).replay;
    if (next == null) break;
    replay = next;
  }
  return replay;
}

/// The spoiler-free share text: colours only, no words.
String shareGrid(String date, List<bool> five, DailyReplay replay) {
  final steps = five.map((correct) => correct ? '🟩' : '🟥').join();
  final rows = [for (final row in replay.rows) row.map((group) => _colours[group]).join()];
  final tally = '${five.where((correct) => correct).length}/${five.length}';
  return ['Bible Games Daily $date', 'Five $steps $tally', 'Connections ${replay.solved.length}/4', ...rows].join('\n');
}

String _key(String word) => word.trim().toLowerCase();

/// What the phone keeps about today's Connections between launches.
class DailyConnectionsSave {
  const DailyConnectionsSave({required this.date, required this.boardId, required this.words, required this.guesses});

  final String date;
  final String boardId;
  final List<String> words;
  final List<List<String>> guesses;

  String encode() => jsonEncode({'date': date, 'boardId': boardId, 'words': words, 'guesses': guesses});

  static DailyConnectionsSave? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = jsonDecode(raw) as Map<String, Object?>;
      return DailyConnectionsSave(
        date: json['date'] as String,
        boardId: json['boardId'] as String,
        words: [for (final word in json['words'] as List<Object?>) word as String],
        guesses: [
          for (final guess in json['guesses'] as List<Object?>) [for (final word in guess as List<Object?>) word as String],
        ],
      );
    } catch (_) {
      return null;
    }
  }
}
