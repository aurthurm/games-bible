import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../together/room_api.dart';
import '../domain/daily_connections.dart';
import '../domain/daily_five.dart';
import '../domain/server_daily.dart';
import 'daily_five_session.dart';

const dailyResultCheckpoint = 'daily-result';

class DailyBoardState {
  const DailyBoardState({
    this.board,
    this.replay = DailyReplay.empty,
    this.order = const [],
    this.selected = const [],
    this.result,
    this.notice,
    this.loaded = false,
  });

  final DailyBoard? board;
  final DailyReplay replay;
  final List<String> order;
  final List<String> selected;
  final DailyResult? result;
  final String? notice;
  final bool loaded;

  bool get done => replay.finished || result != null;

  List<String> get remaining {
    final solved = {
      for (final group in replay.solved) ...?board?.groups[group].words,
    };
    return [for (final word in order) if (!solved.contains(word)) word];
  }

  DailyBoardState copyWith({
    DailyBoard? board,
    DailyReplay? replay,
    List<String>? order,
    List<String>? selected,
    DailyResult? result,
    Object? notice = _keep,
    bool? loaded,
  }) {
    return DailyBoardState(
      board: board ?? this.board,
      replay: replay ?? this.replay,
      order: order ?? this.order,
      selected: selected ?? this.selected,
      result: result ?? this.result,
      notice: notice == _keep ? this.notice : notice as String?,
      loaded: loaded ?? this.loaded,
    );
  }
}

const _keep = Object();

class DailyBoardController extends Notifier<DailyBoardState> {
  @override
  DailyBoardState build() => const DailyBoardState();

  Future<void> open(DailyTrail trail) async {
    final store = ref.read(progressStoreProvider);
    final result = _resultFor(trail.date, await store.loadGameCheckpoint(dailyResultCheckpoint));
    var save = DailyConnectionsSave.decode(await store.loadGameCheckpoint(dailyConnectionsGameId));
    if (save?.date != trail.date) save = null;
    DailyBoard? board;
    if (save != null) board = boardFromPack(ref.read(connectionsPackProvider), id: save.boardId, words: save.words);
    if (board == null && !trail.server) {
      board = localDailyBoard(ref.read(connectionsPackProvider), trail.date, trail.seed);
      save = board == null
          ? null
          : DailyConnectionsSave(date: trail.date, boardId: board.id, words: board.words, guesses: const []);
      if (save != null) await store.saveGameCheckpoint(dailyConnectionsGameId, save.encode());
    }
    if (board == null) {
      state = DailyBoardState(result: result, loaded: true);
      return;
    }
    final replay = replayFrom(board, save?.guesses ?? const []);
    state = DailyBoardState(board: board, replay: replay, order: board.words, result: result, loaded: true);
    await maybeSubmit();
  }

  DailyResult? _resultFor(String date, String? raw) {
    final result = DailyResult.decode(raw);
    return result?.date == date ? result : null;
  }

  void toggle(String word) {
    if (state.done) return;
    final selected = [...state.selected];
    if (!selected.remove(word)) {
      if (selected.length >= 4) return;
      selected.add(word);
    }
    state = state.copyWith(selected: selected, notice: null);
  }

  void clearSelection() => state = state.copyWith(selected: const [], notice: null);

  void shuffle() {
    final order = [...state.order]..shuffle(Random());
    state = state.copyWith(order: order);
  }

  Future<void> submitGuess() async {
    final board = state.board;
    if (board == null || state.done || state.selected.length != 4) return;
    final outcome = guessWords(board, state.replay, state.selected);
    final replay = outcome.replay;
    if (replay == null) {
      state = state.copyWith(notice: _problem(outcome.problem));
      return;
    }
    final store = ref.read(progressStoreProvider);
    final trail = ref.read(dailyFiveControllerProvider);
    final notice = replay.solved.length > state.replay.solved.length
        ? null
        : replay.failed
            ? 'Out of mistakes. The groups are shown below.'
            : replay.lastWasOneAway
                ? 'One away.'
                : 'Not a group.';
    state = state.copyWith(replay: replay, selected: const [], notice: notice);
    if (trail != null) {
      await store.saveGameCheckpoint(
        dailyConnectionsGameId,
        DailyConnectionsSave(
          date: trail.date,
          boardId: board.id,
          words: board.words,
          guesses: replay.guesses,
        ).encode(),
      );
    }
    if (replay.finished && trail != null) {
      final decision = await store.awardXp(
        questionId: '$dailyConnectionsGameId:${trail.date}',
        xp: dailyConnectionsXp * replay.solved.length,
        seed: trail.seed,
        mode: dailyConnectionsGameId,
      );
      await store.recordPlay(gameId: dailyConnectionsGameId, xp: decision.granted);
      await maybeSubmit();
    }
  }

  String _problem(GuessProblem? problem) {
    return switch (problem) {
      GuessProblem.alreadyTried => 'You already tried those four.',
      GuessProblem.solvedGroup => 'One of those words is already placed.',
      _ => 'Pick four different words.',
    };
  }

  /// Sends the finished day once both parts are done. A failure keeps the result on the phone.
  Future<void> maybeSubmit() async {
    final trail = ref.read(dailyFiveControllerProvider);
    final board = state.board;
    if (trail == null || !trail.completed || board == null || !state.replay.finished) return;
    final store = ref.read(progressStoreProvider);
    final five = [for (final step in trail.steps) step.correct];
    var result = state.result;
    if (result == null) {
      final solved = state.replay.solved.length;
      result = DailyResult(
        date: trail.date,
        score: five.where((correct) => correct).length * 100 + solved * 100,
        maxScore: five.length * 100 + 400,
        five: five,
        solved: solved,
        mistakes: state.replay.mistakes,
        grid: shareGrid(trail.date, five, state.replay),
        submitted: false,
      );
      await store.saveGameCheckpoint(dailyResultCheckpoint, result.encode());
      state = state.copyWith(result: result);
    }
    if (!trail.server || result.submitted) return;
    try {
      final reply = await serverCall(
        store,
        'POST',
        '/v1/daily/${trail.date}/result?${tzOffsetQuery()}',
        body: {'five': five, 'connections': {'guesses': state.replay.guesses}},
        make: ref.read(roomApiFactoryProvider),
      );
      if (reply == null || !ref.mounted) return;
      final sent = DailyResult.fromServer(reply, date: trail.date);
      await store.saveGameCheckpoint(dailyResultCheckpoint, sent.encode());
      state = state.copyWith(result: sent, notice: null);
    } on RoomApiException {
      if (ref.mounted) state = state.copyWith(notice: 'Saved on this phone. It will be sent when you are online.');
    }
  }
}

final dailyBoardControllerProvider = NotifierProvider<DailyBoardController, DailyBoardState>(
  DailyBoardController.new,
);
