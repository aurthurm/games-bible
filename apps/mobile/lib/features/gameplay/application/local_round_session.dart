import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../progress/progress_store.dart';
import '../domain/local_round.dart';

class LocalOutcome {
  const LocalOutcome({required this.correct, required this.xpGranted, required this.duplicate});

  final bool correct;
  final int xpGranted;
  final bool duplicate;

  Map<String, Object?> toJson() => {'correct': correct, 'xpGranted': xpGranted, 'duplicate': duplicate};

  factory LocalOutcome.fromJson(Map<String, Object?> json) {
    return LocalOutcome(
      correct: json['correct'] as bool,
      xpGranted: json['xpGranted'] as int,
      duplicate: json['duplicate'] as bool,
    );
  }
}

class LocalState {
  const LocalState({
    required this.phase,
    required this.gameId,
    required this.seed,
    required this.items,
    required this.index,
    required this.selected,
    required this.order,
    required this.typed,
    required this.letters,
    required this.spelled,
    required this.path,
    required this.revealed,
    required this.notice,
    required this.pending,
    required this.sessionXp,
    this.lastCorrect,
  });

  factory LocalState.idle() {
    return const LocalState(
      phase: LocalPhase.idle,
      gameId: '',
      seed: 0,
      items: [],
      index: 0,
      selected: null,
      order: [],
      typed: '',
      letters: [],
      spelled: [],
      path: [],
      revealed: false,
      notice: null,
      pending: null,
      sessionXp: 0,
    );
  }

  final LocalPhase phase;
  final String gameId;
  final int seed;
  final List<LocalItem> items;
  final int index;
  final String? selected;
  final List<String> order;
  final String typed;
  final List<String> letters;
  final List<String> spelled;
  final List<String> path;
  final bool revealed;
  final String? notice;
  final LocalOutcome? pending;
  final int sessionXp;
  final bool? lastCorrect;

  LocalItem? get current => index >= 0 && index < items.length ? items[index] : null;

  LocalState copyWith({
    LocalPhase? phase,
    int? index,
    String? selected,
    bool clearSelected = false,
    List<String>? order,
    String? typed,
    List<String>? letters,
    List<String>? spelled,
    List<String>? path,
    bool? revealed,
    String? notice,
    bool clearNotice = false,
    LocalOutcome? pending,
    bool clearPending = false,
    int? sessionXp,
  }) {
    return LocalState(
      phase: phase ?? this.phase,
      gameId: gameId,
      seed: seed,
      items: items,
      index: index ?? this.index,
      selected: clearSelected ? null : (selected ?? this.selected),
      order: order ?? this.order,
      typed: typed ?? this.typed,
      letters: letters ?? this.letters,
      spelled: spelled ?? this.spelled,
      path: path ?? this.path,
      revealed: revealed ?? this.revealed,
      notice: clearNotice ? null : (notice ?? this.notice),
      pending: clearPending ? null : (pending ?? this.pending),
      sessionXp: sessionXp ?? this.sessionXp,
      lastCorrect: lastCorrect,
    );
  }

  Map<String, Object?> toJson() => {
    'phase': phase.name,
    'gameId': gameId,
    'seed': seed,
    'itemIds': [for (final item in items) item.id],
    'index': index,
    'selected': selected,
    'order': order,
    'typed': typed,
    'letters': letters,
    'spelled': spelled,
    'path': path,
    'revealed': revealed,
    'notice': notice,
    'pending': pending?.toJson(),
    'sessionXp': sessionXp,
    'lastCorrect': lastCorrect,
  };
}

class LocalRoundSession {
  LocalRoundSession({required this.pack, required this.store});

  final LocalRoundPack pack;
  final ProgressStore store;
  LocalState state = LocalState.idle();

  Future<void> start(String gameId, {int? maxItems}) async {
    final game = pack.tryGame(gameId);
    if (game == null) return;
    final seed = await store.takeNamedSeed(gameId);
    var items = gameId == 'adaptive-duel' ? await _duelItem(game) : localSessionForSeed(game, seed);
    if (maxItems != null && maxItems > 0 && items.length > maxItems) {
      items = items.sublist(0, maxItems);
    }
    state = _fresh(game: game, seed: seed, items: items, index: 0, sessionXp: 0);
    await _persist();
  }

  Future<bool> resume(String gameId) async {
    final raw = await store.loadGameCheckpoint(gameId);
    final game = pack.tryGame(gameId);
    if (raw == null || game == null) return false;
    final restored = _decode(game, jsonDecode(raw) as Map<String, Object?>);
    if (restored == null) {
      await store.clearGameCheckpoint(gameId);
      state = LocalState.idle();
      return false;
    }
    state = restored;
    return state.phase != LocalPhase.idle;
  }

  void select(String option) {
    if (state.current == null || state.pending != null) return;
    state = state.copyWith(selected: option, clearNotice: true);
  }

  void toggleOrder(String option) {
    if (state.current == null || state.pending != null) return;
    final order = [...state.order];
    if (order.contains(option)) {
      order.remove(option);
    } else {
      order.add(option);
    }
    state = state.copyWith(order: order, clearNotice: true);
  }

  void type(String value) {
    if (state.pending != null) return;
    state = state.copyWith(typed: value, clearNotice: true);
  }

  void tapLetter(int index) {
    if (state.pending != null || index < 0 || index >= state.letters.length) return;
    final letter = state.letters[index];
    if (letter.isEmpty) return;
    final letters = [...state.letters];
    letters[index] = '';
    state = state.copyWith(letters: letters, spelled: [...state.spelled, letter], clearNotice: true);
  }

  void undoLetter() {
    if (state.pending != null || state.spelled.isEmpty) return;
    final spelled = [...state.spelled];
    final letter = spelled.removeLast();
    final letters = [...state.letters];
    final hole = letters.indexOf('');
    if (hole >= 0) letters[hole] = letter;
    state = state.copyWith(letters: letters, spelled: spelled);
  }

  void tapCell(int row, int column) {
    final item = state.current;
    if (item == null || state.pending != null) return;
    final key = '$row,$column';
    if (state.path.contains(key)) return;
    if (state.path.isNotEmpty && !_adjacent(state.path.last, row, column)) {
      state = state.copyWith(notice: 'Move to a neighbouring letter.');
      return;
    }
    final path = [...state.path, key];
    final word = _word(item, path);
    state = state.copyWith(path: path, clearNotice: true);
    if (word == item.answer) {
      state = state.copyWith(selected: word);
    }
  }

  void revealPrompt() {
    if (state.pending != null) return;
    state = state.copyWith(revealed: true);
  }

  Future<void> submit() async {
    final game = pack.tryGame(state.gameId);
    final item = state.current;
    if (game == null || item == null || state.pending != null) return;
    final found = state.path.isEmpty ? null : _word(item, state.path);
    final ready = switch (game.kind) {
      LocalKind.choose || LocalKind.act => state.selected != null,
      LocalKind.order => state.order.length == item.options.length,
      LocalKind.type => state.typed.trim().isNotEmpty,
      LocalKind.spell => state.spelled.isNotEmpty,
      LocalKind.grid => found == item.answer,
    };
    if (!ready) {
      state = state.copyWith(notice: 'Answer to continue.');
      return;
    }
    final correct = localAnswerMatches(
      game.kind,
      item,
      selected: state.selected,
      order: state.order,
      typed: state.typed,
      spelled: state.spelled.join(),
      found: found,
    );
    final decision = await store.awardXp(
      questionId: '${state.gameId}:${item.id}',
      xp: xpForLocal(correct: correct),
      seed: state.seed,
      mode: state.gameId,
    );
    await store.recordPlay(gameId: state.gameId, xp: decision.granted);
    state = state.copyWith(
      clearNotice: true,
      pending: LocalOutcome(correct: correct, xpGranted: decision.granted, duplicate: decision.duplicate),
      sessionXp: state.sessionXp + decision.granted,
    );
    await _persist();
  }

  Future<void> continueRound() async {
    final game = pack.tryGame(state.gameId);
    if (game == null || state.pending == null) return;
    final next = state.index + 1;
    final done = next >= state.items.length;
    if (done) {
      state = LocalState(
        phase: LocalPhase.complete,
        gameId: state.gameId,
        seed: state.seed,
        items: state.items,
        index: next,
        selected: null,
        order: const [],
        typed: '',
        letters: const [],
        spelled: const [],
        path: const [],
        revealed: false,
        notice: null,
        pending: null,
        sessionXp: state.sessionXp,
        lastCorrect: state.pending!.correct,
      );
    } else {
      state = _fresh(
        game: game,
        seed: state.seed,
        items: state.items,
        index: next,
        sessionXp: state.sessionXp,
        phase: LocalPhase.playing,
      );
    }
    await _persist();
  }

  Future<void> pause() => _persist();

  LocalState _fresh({
    required LocalGame game,
    required int seed,
    required List<LocalItem> items,
    required int index,
    required int sessionXp,
    LocalPhase phase = LocalPhase.playing,
  }) {
    final item = items[index];
    return LocalState(
      phase: phase,
      gameId: game.id,
      seed: seed,
      items: items,
      index: index,
      selected: null,
      order: const [],
      typed: '',
      letters: _shuffle(item.answer.split(''), seed + index),
      spelled: const [],
      path: const [],
      revealed: false,
      notice: null,
      pending: null,
      sessionXp: sessionXp,
    );
  }

  LocalState? _decode(LocalGame game, Map<String, Object?> json) {
    final items = <LocalItem>[];
    for (final id in json['itemIds'] as List<Object?>) {
      for (final item in game.items) {
        if (item.id == id && !item.withdrawn) items.add(item);
      }
    }
    if (items.isEmpty) return null;
    final pending = json['pending'];
    return LocalState(
      phase: json['phase'] == 'complete' ? LocalPhase.complete : LocalPhase.playing,
      gameId: game.id,
      seed: json['seed'] as int,
      items: items,
      index: (json['index'] as int).clamp(0, items.length),
      selected: json['selected'] as String?,
      order: [for (final entry in json['order'] as List<Object?>) entry as String],
      typed: json['typed'] as String? ?? '',
      letters: [for (final entry in json['letters'] as List<Object?>) entry as String],
      spelled: [for (final entry in json['spelled'] as List<Object?>) entry as String],
      path: [for (final entry in json['path'] as List<Object?>) entry as String],
      revealed: json['revealed'] as bool? ?? false,
      notice: json['notice'] as String?,
      pending: pending is Map<String, Object?> ? LocalOutcome.fromJson(pending) : null,
      sessionXp: json['sessionXp'] as int,
      lastCorrect: json['lastCorrect'] as bool?,
    );
  }

  List<String> _shuffle(List<String> letters, int seed) {
    final copy = [...letters];
    final random = Random(seed);
    for (var index = copy.length - 1; index > 0; index--) {
      final swap = random.nextInt(index + 1);
      final current = copy[index];
      copy[index] = copy[swap];
      copy[swap] = current;
    }
    if (copy.join() == letters.join() && copy.length > 1) {
      final first = copy.removeAt(0);
      copy.add(first);
    }
    return copy;
  }

  bool _adjacent(String previous, int row, int column) {
    final parts = previous.split(',');
    final lastRow = int.parse(parts[0]);
    final lastColumn = int.parse(parts[1]);
    final dRow = (lastRow - row).abs();
    final dColumn = (lastColumn - column).abs();
    return dRow <= 1 && dColumn <= 1 && (dRow + dColumn) > 0;
  }

  String _word(LocalItem item, List<String> path) {
    final buffer = StringBuffer();
    for (final cell in path) {
      final parts = cell.split(',');
      buffer.write(item.grid[int.parse(parts[0])][int.parse(parts[1])]);
    }
    return buffer.toString();
  }

  Future<List<LocalItem>> _duelItem(LocalGame game) async {
    final raw = await store.loadGameCheckpoint(game.id);
    var harder = false;
    if (raw != null) {
      final saved = jsonDecode(raw);
      if (saved is Map<String, Object?> && saved['lastCorrect'] == true) harder = true;
    }
    final wanted = harder ? 'duel-next' : 'duel-practice';
    return [game.active.firstWhere((item) => item.id == wanted)];
  }

  Future<void> _persist() async {
    if (state.phase == LocalPhase.idle || state.gameId.isEmpty) return;
    await store.saveGameCheckpoint(state.gameId, jsonEncode(state.toJson()));
  }
}

class LocalRoundController extends Notifier<LocalState> {
  LocalRoundSession? _session;

  LocalRoundSession get _live {
    return _session ??= LocalRoundSession(pack: ref.read(localRoundPackProvider), store: ref.read(progressStoreProvider));
  }

  @override
  LocalState build() => LocalState.idle();

  Future<void> start(String gameId, {int? maxItems}) async {
    await _live.start(gameId, maxItems: maxItems);
    state = _live.state;
    ref.invalidate(homeSnapshotProvider);
  }

  Future<bool> resume(String gameId) async {
    final restored = await _live.resume(gameId);
    state = _live.state;
    return restored;
  }

  void select(String option) {
    _live.select(option);
    state = _live.state;
  }

  void toggleOrder(String option) {
    _live.toggleOrder(option);
    state = _live.state;
  }

  void type(String value) {
    _live.type(value);
    state = _live.state;
  }

  void tapLetter(int index) {
    _live.tapLetter(index);
    state = _live.state;
  }

  void undoLetter() {
    _live.undoLetter();
    state = _live.state;
  }

  void tapCell(int row, int column) {
    _live.tapCell(row, column);
    state = _live.state;
  }

  void revealPrompt() {
    _live.revealPrompt();
    state = _live.state;
  }

  Future<void> submit() async {
    await _live.submit();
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

final localRoundControllerProvider = NotifierProvider<LocalRoundController, LocalState>(LocalRoundController.new);
