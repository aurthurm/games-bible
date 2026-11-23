import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../progress/progress_store.dart';
import '../domain/who_said_it.dart';

class WhoSaidOutcome {
  const WhoSaidOutcome({
    required this.correct,
    required this.xpGranted,
    required this.duplicate,
    required this.selected,
  });

  final bool correct;
  final int xpGranted;
  final bool duplicate;
  final String selected;

  Map<String, Object?> toJson() => {
    'correct': correct,
    'xpGranted': xpGranted,
    'duplicate': duplicate,
    'selected': selected,
  };

  factory WhoSaidOutcome.fromJson(Map<String, Object?> json) {
    return WhoSaidOutcome(
      correct: json['correct'] as bool,
      xpGranted: json['xpGranted'] as int,
      duplicate: json['duplicate'] as bool,
      selected: json['selected'] as String,
    );
  }
}

class WhoSaidState {
  const WhoSaidState({
    required this.phase,
    required this.seed,
    required this.items,
    required this.index,
    required this.selected,
    required this.notice,
    required this.pending,
    required this.sessionXp,
  });

  factory WhoSaidState.idle() {
    return const WhoSaidState(
      phase: WhoSaidPhase.idle,
      seed: 0,
      items: [],
      index: 0,
      selected: null,
      notice: null,
      pending: null,
      sessionXp: 0,
    );
  }

  final WhoSaidPhase phase;
  final int seed;
  final List<WhoSaidItem> items;
  final int index;
  final String? selected;
  final String? notice;
  final WhoSaidOutcome? pending;
  final int sessionXp;

  WhoSaidItem? get current => index >= 0 && index < items.length ? items[index] : null;

  WhoSaidState copyWith({
    WhoSaidPhase? phase,
    int? index,
    String? selected,
    bool clearSelected = false,
    String? notice,
    bool clearNotice = false,
    WhoSaidOutcome? pending,
    bool clearPending = false,
    int? sessionXp,
  }) {
    return WhoSaidState(
      phase: phase ?? this.phase,
      seed: seed,
      items: items,
      index: index ?? this.index,
      selected: clearSelected ? null : (selected ?? this.selected),
      notice: clearNotice ? null : (notice ?? this.notice),
      pending: clearPending ? null : (pending ?? this.pending),
      sessionXp: sessionXp ?? this.sessionXp,
    );
  }

  Map<String, Object?> toJson() => {
    'phase': phase.name,
    'seed': seed,
    'itemIds': [for (final item in items) item.id],
    'index': index,
    'selected': selected,
    'notice': notice,
    'pending': pending?.toJson(),
    'sessionXp': sessionXp,
  };

  static WhoSaidState? fromJson(WhoSaidPack pack, Map<String, Object?> json) {
    final items = <WhoSaidItem>[];
    for (final id in json['itemIds'] as List<Object?>) {
      final item = pack.tryById(id as String);
      if (item == null || item.withdrawn) continue;
      items.add(item);
    }
    if (items.isEmpty) return null;
    final pending = json['pending'];
    return WhoSaidState(
      phase: json['phase'] == 'complete' ? WhoSaidPhase.complete : WhoSaidPhase.playing,
      seed: json['seed'] as int,
      items: items,
      index: (json['index'] as int).clamp(0, items.length),
      selected: json['selected'] as String?,
      notice: json['notice'] as String?,
      pending: pending is Map<String, Object?> ? WhoSaidOutcome.fromJson(pending) : null,
      sessionXp: json['sessionXp'] as int,
    );
  }
}

class WhoSaidSession {
  WhoSaidSession({required this.pack, required this.store});

  final WhoSaidPack pack;
  final ProgressStore store;
  WhoSaidState state = WhoSaidState.idle();

  Future<void> startNew() async {
    final seed = await store.takeNamedSeed(whoSaidItGameId);
    state = WhoSaidState(
      phase: WhoSaidPhase.playing,
      seed: seed,
      items: whoSaidSessionForSeed(pack, seed),
      index: 0,
      selected: null,
      notice: null,
      pending: null,
      sessionXp: 0,
    );
    await _persist();
  }

  Future<bool> resume() async {
    final raw = await store.loadGameCheckpoint(whoSaidItGameId);
    if (raw == null) return false;
    final restored = WhoSaidState.fromJson(pack, jsonDecode(raw) as Map<String, Object?>);
    if (restored == null) {
      await store.clearGameCheckpoint(whoSaidItGameId);
      state = WhoSaidState.idle();
      return false;
    }
    state = restored;
    return state.phase != WhoSaidPhase.idle;
  }

  void select(String option) {
    final item = state.current;
    if (item == null || state.pending != null || !item.options.contains(option)) return;
    state = state.copyWith(selected: option, clearNotice: true);
  }

  Future<void> submit() async {
    final item = state.current;
    if (item == null || state.pending != null) return;
    final selected = state.selected;
    if (selected == null) {
      state = state.copyWith(notice: 'Choose a speaker to continue.');
      return;
    }
    final correct = whoSaidMatches(item, selected);
    final decision = await store.awardXp(
      questionId: item.id,
      xp: xpForWhoSaid(correct: correct),
      seed: state.seed,
      mode: 'who-said-it',
    );
    await store.recordPlay(gameId: whoSaidItGameId, xp: decision.granted);
    state = state.copyWith(
      clearNotice: true,
      pending: WhoSaidOutcome(
        correct: correct,
        xpGranted: decision.granted,
        duplicate: decision.duplicate,
        selected: selected,
      ),
      sessionXp: state.sessionXp + decision.granted,
    );
    await _persist();
  }

  Future<void> continueRound() async {
    if (state.current == null || state.pending == null) return;
    final next = state.index + 1;
    final done = next >= state.items.length;
    state = state.copyWith(
      index: next,
      phase: done ? WhoSaidPhase.complete : WhoSaidPhase.playing,
      clearSelected: true,
      clearNotice: true,
      clearPending: true,
    );
    await _persist();
  }

  Future<void> pause() => _persist();

  Future<void> _persist() async {
    if (state.phase == WhoSaidPhase.idle) return;
    await store.saveGameCheckpoint(whoSaidItGameId, jsonEncode(state.toJson()));
  }
}

class WhoSaidController extends Notifier<WhoSaidState> {
  WhoSaidSession? _session;

  WhoSaidSession get _live {
    return _session ??= WhoSaidSession(pack: ref.read(whoSaidPackProvider), store: ref.read(progressStoreProvider));
  }

  @override
  WhoSaidState build() => WhoSaidState.idle();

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

  void select(String option) {
    _live.select(option);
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

final whoSaidControllerProvider = NotifierProvider<WhoSaidController, WhoSaidState>(WhoSaidController.new);
