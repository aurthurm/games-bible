import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../progress/progress_store.dart';
import '../domain/chapter_challenge.dart';

class ChapterOutcome {
  const ChapterOutcome({
    required this.correct,
    required this.xpEarned,
    required this.xpGranted,
    required this.duplicate,
    required this.selected,
  });

  final bool correct;
  final int xpEarned;
  final int xpGranted;
  final bool duplicate;
  final String selected;

  Map<String, Object?> toJson() => {
    'correct': correct,
    'xpEarned': xpEarned,
    'xpGranted': xpGranted,
    'duplicate': duplicate,
    'selected': selected,
  };

  factory ChapterOutcome.fromJson(Map<String, Object?> json) {
    return ChapterOutcome(
      correct: json['correct'] as bool,
      xpEarned: json['xpEarned'] as int,
      xpGranted: json['xpGranted'] as int,
      duplicate: json['duplicate'] as bool,
      selected: json['selected'] as String,
    );
  }
}

class ChapterRound {
  const ChapterRound({
    required this.questionId,
    required this.correct,
    required this.xpGranted,
    required this.duplicate,
  });

  final String questionId;
  final bool correct;
  final int xpGranted;
  final bool duplicate;

  Map<String, Object?> toJson() => {
    'questionId': questionId,
    'correct': correct,
    'xpGranted': xpGranted,
    'duplicate': duplicate,
  };

  factory ChapterRound.fromJson(Map<String, Object?> json) {
    return ChapterRound(
      questionId: json['questionId'] as String,
      correct: json['correct'] as bool,
      xpGranted: json['xpGranted'] as int,
      duplicate: json['duplicate'] as bool,
    );
  }
}

class ChapterState {
  const ChapterState({
    required this.phase,
    required this.seed,
    required this.chapter,
    required this.index,
    required this.selected,
    required this.notice,
    required this.pending,
    required this.sessionXp,
    required this.rounds,
  });

  factory ChapterState.idle() {
    return const ChapterState(
      phase: ChapterPhase.idle,
      seed: 0,
      chapter: null,
      index: 0,
      selected: null,
      notice: null,
      pending: null,
      sessionXp: 0,
      rounds: [],
    );
  }

  final ChapterPhase phase;
  final int seed;
  final ChapterItem? chapter;
  final int index;
  final String? selected;
  final String? notice;
  final ChapterOutcome? pending;
  final int sessionXp;
  final List<ChapterRound> rounds;

  ChapterQuestion? get current {
    final item = chapter;
    if (item == null || index < 0 || index >= item.questions.length) return null;
    return item.questions[index];
  }

  ChapterState copyWith({
    ChapterPhase? phase,
    int? index,
    String? selected,
    bool clearSelected = false,
    String? notice,
    bool clearNotice = false,
    ChapterOutcome? pending,
    bool clearPending = false,
    int? sessionXp,
    List<ChapterRound>? rounds,
  }) {
    return ChapterState(
      phase: phase ?? this.phase,
      seed: seed,
      chapter: chapter,
      index: index ?? this.index,
      selected: clearSelected ? null : (selected ?? this.selected),
      notice: clearNotice ? null : (notice ?? this.notice),
      pending: clearPending ? null : (pending ?? this.pending),
      sessionXp: sessionXp ?? this.sessionXp,
      rounds: rounds ?? this.rounds,
    );
  }

  Map<String, Object?> toJson() => {
    'phase': phase.name,
    'seed': seed,
    'chapterId': chapter?.id,
    'index': index,
    'selected': selected,
    'notice': notice,
    'pending': pending?.toJson(),
    'sessionXp': sessionXp,
    'rounds': [for (final round in rounds) round.toJson()],
  };

  static ChapterState? fromJson(ChapterPack pack, Map<String, Object?> json) {
    final chapter = pack.tryById(json['chapterId'] as String);
    if (chapter == null || chapter.withdrawn) return null;
    final pending = json['pending'];
    return ChapterState(
      phase: json['phase'] == 'complete' ? ChapterPhase.complete : ChapterPhase.playing,
      seed: json['seed'] as int,
      chapter: chapter,
      index: (json['index'] as int).clamp(0, chapter.questions.length),
      selected: json['selected'] as String?,
      notice: json['notice'] as String?,
      pending: pending is Map<String, Object?> ? ChapterOutcome.fromJson(pending) : null,
      sessionXp: json['sessionXp'] as int,
      rounds: [for (final round in json['rounds'] as List<Object?>) ChapterRound.fromJson(round as Map<String, Object?>)],
    );
  }
}

class ChapterSession {
  ChapterSession({required this.pack, required this.store});

  final ChapterPack pack;
  final ProgressStore store;
  ChapterState state = ChapterState.idle();

  Future<void> startNew() async {
    final seed = await store.takeNamedSeed(chapterGameId);
    final chapter = chapterForSeed(pack, seed);
    state = ChapterState(
      phase: ChapterPhase.playing,
      seed: seed,
      chapter: chapter,
      index: 0,
      selected: null,
      notice: null,
      pending: null,
      sessionXp: 0,
      rounds: const [],
    );
    await _persist();
  }

  Future<bool> resume() async {
    final raw = await store.loadGameCheckpoint(chapterGameId);
    if (raw == null) return false;
    final restored = ChapterState.fromJson(pack, jsonDecode(raw) as Map<String, Object?>);
    if (restored == null) {
      await store.clearGameCheckpoint(chapterGameId);
      state = ChapterState.idle();
      return false;
    }
    state = restored;
    return state.phase != ChapterPhase.idle;
  }

  void select(String option) {
    final question = state.current;
    if (question == null || state.pending != null) return;
    if (!question.options.contains(option)) return;
    state = state.copyWith(selected: option, clearNotice: true);
  }

  Future<void> submit() async {
    final question = state.current;
    if (question == null || state.pending != null) return;
    final selected = state.selected;
    if (selected == null) {
      state = state.copyWith(notice: 'Choose an answer to continue.');
      return;
    }
    final correct = chapterAnswerMatches(question, selected);
    final earned = xpForChapter(correct: correct);
    final decision = await store.awardXp(
      questionId: question.id,
      xp: earned,
      seed: state.seed,
      mode: 'chapter',
    );
    await store.recordPlay(gameId: chapterGameId, xp: decision.granted);
    state = state.copyWith(
      clearNotice: true,
      pending: ChapterOutcome(
        correct: correct,
        xpEarned: earned,
        xpGranted: decision.granted,
        duplicate: decision.duplicate,
        selected: selected,
      ),
      sessionXp: state.sessionXp + decision.granted,
    );
    await _persist();
  }

  Future<void> continueRound() async {
    final chapter = state.chapter;
    final pending = state.pending;
    final question = state.current;
    if (chapter == null || pending == null || question == null) return;
    final rounds = [
      ...state.rounds,
      ChapterRound(
        questionId: question.id,
        correct: pending.correct,
        xpGranted: pending.xpGranted,
        duplicate: pending.duplicate,
      ),
    ];
    final next = state.index + 1;
    final done = next >= chapter.questions.length;
    state = state.copyWith(
      rounds: rounds,
      index: next,
      phase: done ? ChapterPhase.complete : ChapterPhase.playing,
      clearSelected: true,
      clearNotice: true,
      clearPending: true,
    );
    await _persist();
  }

  Future<void> pause() => _persist();

  Future<void> _persist() async {
    if (state.phase == ChapterPhase.idle) return;
    await store.saveGameCheckpoint(chapterGameId, jsonEncode(state.toJson()));
  }
}

class ChapterController extends Notifier<ChapterState> {
  ChapterSession? _session;

  ChapterSession get _live {
    return _session ??= ChapterSession(pack: ref.read(chapterPackProvider), store: ref.read(progressStoreProvider));
  }

  @override
  ChapterState build() => ChapterState.idle();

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

final chapterControllerProvider = NotifierProvider<ChapterController, ChapterState>(ChapterController.new);
