import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../progress/progress_store.dart';
import '../domain/connections.dart';

class ConnectionsOutcome {
  const ConnectionsOutcome({
    required this.correctCount,
    required this.wrongCount,
    required this.xpGranted,
    required this.boardComplete,
  });

  final int correctCount;
  final int wrongCount;
  final int xpGranted;
  final bool boardComplete;

  Map<String, Object?> toJson() => {
    'correctCount': correctCount,
    'wrongCount': wrongCount,
    'xpGranted': xpGranted,
    'boardComplete': boardComplete,
  };

  factory ConnectionsOutcome.fromJson(Map<String, Object?> json) {
    return ConnectionsOutcome(
      correctCount: json['correctCount'] as int,
      wrongCount: json['wrongCount'] as int,
      xpGranted: json['xpGranted'] as int,
      boardComplete: json['boardComplete'] as bool,
    );
  }
}

class ConnectionsRound {
  const ConnectionsRound({required this.boardId, required this.title, required this.xpGranted});

  final String boardId;
  final String title;
  final int xpGranted;

  Map<String, Object?> toJson() => {'boardId': boardId, 'title': title, 'xpGranted': xpGranted};

  factory ConnectionsRound.fromJson(Map<String, Object?> json) {
    return ConnectionsRound(
      boardId: json['boardId'] as String,
      title: json['title'] as String,
      xpGranted: json['xpGranted'] as int,
    );
  }
}

class ConnectionsState {
  const ConnectionsState({
    required this.phase,
    required this.seed,
    required this.boards,
    required this.index,
    required this.bank,
    required this.placement,
    required this.solved,
    required this.selectedWord,
    required this.notice,
    required this.pending,
    required this.sessionXp,
    required this.rounds,
  });

  factory ConnectionsState.idle() {
    return const ConnectionsState(
      phase: ConnectionsPhase.idle,
      seed: 0,
      boards: [],
      index: 0,
      bank: [],
      placement: {},
      solved: {},
      selectedWord: null,
      notice: null,
      pending: null,
      sessionXp: 0,
      rounds: [],
    );
  }

  final ConnectionsPhase phase;
  final int seed;
  final List<ConnectionBoard> boards;
  final int index;
  final List<String> bank;
  final Map<String, String> placement;
  final Set<String> solved;
  final String? selectedWord;
  final String? notice;
  final ConnectionsOutcome? pending;
  final int sessionXp;
  final List<ConnectionsRound> rounds;

  ConnectionBoard? get current => index >= 0 && index < boards.length ? boards[index] : null;

  ConnectionsState copyWith({
    ConnectionsPhase? phase,
    int? index,
    List<String>? bank,
    Map<String, String>? placement,
    Set<String>? solved,
    String? selectedWord,
    bool clearSelected = false,
    String? notice,
    bool clearNotice = false,
    ConnectionsOutcome? pending,
    bool clearPending = false,
    int? sessionXp,
    List<ConnectionsRound>? rounds,
  }) {
    return ConnectionsState(
      phase: phase ?? this.phase,
      seed: seed,
      boards: boards,
      index: index ?? this.index,
      bank: bank ?? this.bank,
      placement: placement ?? this.placement,
      solved: solved ?? this.solved,
      selectedWord: clearSelected ? null : (selectedWord ?? this.selectedWord),
      notice: clearNotice ? null : (notice ?? this.notice),
      pending: clearPending ? null : (pending ?? this.pending),
      sessionXp: sessionXp ?? this.sessionXp,
      rounds: rounds ?? this.rounds,
    );
  }

  Map<String, Object?> toJson() => {
    'phase': phase.name,
    'seed': seed,
    'boardIds': [for (final board in boards) board.id],
    'index': index,
    'bank': bank,
    'placement': placement,
    'solved': solved.toList(),
    'selectedWord': selectedWord,
    'notice': notice,
    'pending': pending?.toJson(),
    'sessionXp': sessionXp,
    'rounds': [for (final round in rounds) round.toJson()],
  };

  static ConnectionsState? fromJson(ConnectionsPack pack, Map<String, Object?> json) {
    final boards = <ConnectionBoard>[];
    for (final id in json['boardIds'] as List<Object?>) {
      final board = pack.tryById(id as String);
      if (board == null || board.withdrawn) continue;
      boards.add(board);
    }
    if (boards.isEmpty) return null;
    final pending = json['pending'];
    final placement = <String, String>{};
    final rawPlacement = json['placement'];
    if (rawPlacement is Map) {
      for (final entry in rawPlacement.entries) {
        placement['${entry.key}'] = '${entry.value}';
      }
    }
    return ConnectionsState(
      phase: json['phase'] == 'complete' ? ConnectionsPhase.complete : ConnectionsPhase.playing,
      seed: json['seed'] as int,
      boards: boards,
      index: (json['index'] as int).clamp(0, boards.length),
      bank: [for (final word in json['bank'] as List<Object?>) word as String],
      placement: placement,
      solved: {for (final id in json['solved'] as List<Object?>) id as String},
      selectedWord: json['selectedWord'] as String?,
      notice: json['notice'] as String?,
      pending: pending is Map<String, Object?> ? ConnectionsOutcome.fromJson(pending) : null,
      sessionXp: json['sessionXp'] as int,
      rounds: [
        for (final round in json['rounds'] as List<Object?>) ConnectionsRound.fromJson(round as Map<String, Object?>),
      ],
    );
  }
}

class ConnectionsSession {
  ConnectionsSession({required this.pack, required this.store});

  final ConnectionsPack pack;
  final ProgressStore store;
  ConnectionsState state = ConnectionsState.idle();

  Future<void> startNew() async {
    final seed = await store.takeNamedSeed(connectionsGameId);
    final boards = connectionsSessionForSeed(pack, seed);
    state = _playing(seed: seed, boards: boards);
    await _persist();
  }

  Future<bool> resume() async {
    final raw = await store.loadGameCheckpoint(connectionsGameId);
    if (raw == null) return false;
    final restored = ConnectionsState.fromJson(pack, jsonDecode(raw) as Map<String, Object?>);
    if (restored == null) {
      await store.clearGameCheckpoint(connectionsGameId);
      state = ConnectionsState.idle();
      return false;
    }
    state = restored;
    return state.phase != ConnectionsPhase.idle;
  }

  void selectWord(String word) {
    final board = state.current;
    if (board == null || state.pending != null) return;
    if (!board.words.contains(word)) return;
    final groupId = state.placement[word];
    if (groupId != null) {
      if (state.solved.contains(groupId)) return;
      final placement = Map<String, String>.from(state.placement)..remove(word);
      state = state.copyWith(
        placement: placement,
        bank: [...state.bank, word],
        clearSelected: true,
        clearNotice: true,
      );
      return;
    }
    state = state.copyWith(
      selectedWord: state.selectedWord == word ? null : word,
      clearSelected: state.selectedWord == word,
      clearNotice: true,
    );
  }

  void placeSelected(String groupId) {
    final board = state.current;
    final word = state.selectedWord;
    if (board == null || word == null || state.pending != null) return;
    final group = board.groupById(groupId);
    if (group == null || state.solved.contains(groupId)) return;
    final placed = [for (final entry in state.placement.entries) if (entry.value == groupId) entry.key];
    if (placed.length >= 4 && !placed.contains(word)) return;
    final placement = Map<String, String>.from(state.placement);
    placement[word] = groupId;
    final bank = [for (final item in state.bank) if (item != word) item];
    state = state.copyWith(placement: placement, bank: bank, clearSelected: true, clearNotice: true);
  }

  Future<void> check() async {
    final board = state.current;
    if (board == null || state.pending != null) return;
    final ready = <ConnectionGroup>[];
    for (final group in board.groups) {
      if (state.solved.contains(group.id)) continue;
      final placed = [for (final entry in state.placement.entries) if (entry.value == group.id) entry.key];
      if (placed.length == 4) ready.add(group);
    }
    if (ready.isEmpty) {
      state = state.copyWith(notice: 'Place four words in a group.');
      return;
    }
    final placement = Map<String, String>.from(state.placement);
    final solved = {...state.solved};
    var correctCount = 0;
    var wrongCount = 0;
    var granted = 0;
    for (final group in ready) {
      final placed = [for (final entry in placement.entries) if (entry.value == group.id) entry.key];
      if (!group.matches(placed)) {
        wrongCount += 1;
        placement.removeWhere((_, id) => id == group.id);
        await store.recordPlay(gameId: connectionsGameId, xp: 0);
        continue;
      }
      final decision = await store.awardXp(
        questionId: '${board.id}:${group.id}',
        xp: xpForConnections(correct: true),
        seed: state.seed,
        mode: 'connections',
      );
      await store.recordPlay(gameId: connectionsGameId, xp: decision.granted);
      solved.add(group.id);
      correctCount += 1;
      granted += decision.granted;
    }
    final bank = [
      for (final word in board.words)
        if (!placement.containsKey(word)) word,
    ];
    state = state.copyWith(
      placement: placement,
      bank: bank,
      solved: solved,
      clearSelected: true,
      clearNotice: true,
      pending: ConnectionsOutcome(
        correctCount: correctCount,
        wrongCount: wrongCount,
        xpGranted: granted,
        boardComplete: solved.length == board.groups.length,
      ),
      sessionXp: state.sessionXp + granted,
    );
    await _persist();
  }

  Future<void> continueRound() async {
    final board = state.current;
    final pending = state.pending;
    if (board == null || pending == null) return;
    if (!pending.boardComplete) {
      state = state.copyWith(clearPending: true);
      await _persist();
      return;
    }
    final rounds = [
      ...state.rounds,
      ConnectionsRound(boardId: board.id, title: board.title, xpGranted: pending.xpGranted),
    ];
    final next = state.index + 1;
    final done = next >= state.boards.length;
    if (done) {
      state = ConnectionsState(
        phase: ConnectionsPhase.complete,
        seed: state.seed,
        boards: state.boards,
        index: next,
        bank: const [],
        placement: const {},
        solved: const {},
        selectedWord: null,
        notice: null,
        pending: null,
        sessionXp: state.sessionXp,
        rounds: rounds,
      );
    } else {
      final following = state.boards[next];
      state = ConnectionsState(
        phase: ConnectionsPhase.playing,
        seed: state.seed,
        boards: state.boards,
        index: next,
        bank: shuffledWords(following, state.seed + next),
        placement: const {},
        solved: const {},
        selectedWord: null,
        notice: null,
        pending: null,
        sessionXp: state.sessionXp,
        rounds: rounds,
      );
    }
    await _persist();
  }

  Future<void> pause() => _persist();

  ConnectionsState _playing({required int seed, required List<ConnectionBoard> boards}) {
    return ConnectionsState(
      phase: ConnectionsPhase.playing,
      seed: seed,
      boards: boards,
      index: 0,
      bank: shuffledWords(boards.first, seed),
      placement: const {},
      solved: const {},
      selectedWord: null,
      notice: null,
      pending: null,
      sessionXp: 0,
      rounds: const [],
    );
  }

  Future<void> _persist() async {
    if (state.phase == ConnectionsPhase.idle) return;
    await store.saveGameCheckpoint(connectionsGameId, jsonEncode(state.toJson()));
  }
}

class ConnectionsController extends Notifier<ConnectionsState> {
  ConnectionsSession? _session;

  ConnectionsSession get _live {
    return _session ??= ConnectionsSession(pack: ref.read(connectionsPackProvider), store: ref.read(progressStoreProvider));
  }

  @override
  ConnectionsState build() => ConnectionsState.idle();

  Future<void> startNew() async {
    await _live.startNew();
    state = _live.state;
    ref.invalidate(homeSnapshotProvider);
  }

  Future<bool> resume() async {
    final restored = await _live.resume();
    state = _live.state;
    return restored;
  }

  void selectWord(String word) {
    _live.selectWord(word);
    state = _live.state;
  }

  void placeSelected(String groupId) {
    _live.placeSelected(groupId);
    state = _live.state;
  }

  Future<void> check() async {
    await _live.check();
    state = _live.state;
    ref.invalidate(homeSnapshotProvider);
  }

  Future<void> continueRound() async {
    await _live.continueRound();
    state = _live.state;
  }

  Future<void> pause() async {
    await _live.pause();
    state = _live.state;
    ref.invalidate(homeSnapshotProvider);
  }
}

final connectionsControllerProvider = NotifierProvider<ConnectionsController, ConnectionsState>(ConnectionsController.new);
