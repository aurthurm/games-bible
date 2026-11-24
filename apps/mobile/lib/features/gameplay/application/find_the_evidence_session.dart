import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../progress/progress_store.dart';
import '../domain/find_the_evidence.dart';

enum EvidencePhase { idle, playing, complete }

class EvidenceOutcome {
  const EvidenceOutcome({
    required this.correct,
    required this.xpEarned,
    required this.xpGranted,
    required this.duplicate,
    required this.selectedPassageId,
  });

  final bool correct;
  final int xpEarned;
  final int xpGranted;
  final bool duplicate;
  final String selectedPassageId;

  Map<String, Object?> toJson() => {
    'correct': correct,
    'xpEarned': xpEarned,
    'xpGranted': xpGranted,
    'duplicate': duplicate,
    'selectedPassageId': selectedPassageId,
  };

  factory EvidenceOutcome.fromJson(Map<String, Object?> json) {
    return EvidenceOutcome(
      correct: json['correct'] as bool,
      xpEarned: json['xpEarned'] as int,
      xpGranted: json['xpGranted'] as int,
      duplicate: json['duplicate'] as bool,
      selectedPassageId: json['selectedPassageId'] as String,
    );
  }
}

class EvidenceRound {
  const EvidenceRound({
    required this.questionId,
    required this.claim,
    required this.correct,
    required this.xpGranted,
    required this.duplicate,
    this.hintUsed = false,
    this.reference = '',
  });

  final String questionId;
  final String claim;
  final bool correct;
  final int xpGranted;
  final bool duplicate;
  final bool hintUsed;
  final String reference;

  String get verse => reference.isEmpty ? claim : reference;

  Map<String, Object?> toJson() => {
    'questionId': questionId,
    'claim': claim,
    'correct': correct,
    'xpGranted': xpGranted,
    'duplicate': duplicate,
    'hintUsed': hintUsed,
    'reference': reference,
  };

  factory EvidenceRound.fromJson(Map<String, Object?> json) {
    return EvidenceRound(
      questionId: json['questionId'] as String,
      claim: json['claim'] as String,
      correct: json['correct'] as bool,
      xpGranted: json['xpGranted'] as int,
      duplicate: json['duplicate'] as bool,
      hintUsed: json['hintUsed'] as bool? ?? false,
      reference: json['reference'] as String? ?? '',
    );
  }
}

class EvidenceState {
  const EvidenceState({
    required this.phase,
    required this.seed,
    required this.items,
    required this.index,
    required this.selectedPassageId,
    required this.notice,
    required this.pending,
    required this.sessionXp,
    required this.rounds,
    this.book,
  });

  factory EvidenceState.idle() {
    return const EvidenceState(
      phase: EvidencePhase.idle,
      seed: 0,
      items: [],
      index: 0,
      selectedPassageId: null,
      notice: null,
      pending: null,
      sessionXp: 0,
      rounds: [],
    );
  }

  final EvidencePhase phase;
  final int seed;
  final List<EvidenceItem> items;
  final int index;
  final String? selectedPassageId;
  final String? notice;
  final EvidenceOutcome? pending;
  final int sessionXp;
  final List<EvidenceRound> rounds;
  final String? book;

  EvidenceItem? get current {
    if (phase != EvidencePhase.playing || index < 0 || index >= items.length) return null;
    return items[index];
  }

  EvidenceState copyWith({
    EvidencePhase? phase,
    int? seed,
    List<EvidenceItem>? items,
    int? index,
    Object? selectedPassageId = _keep,
    Object? notice = _keep,
    Object? pending = _keep,
    int? sessionXp,
    List<EvidenceRound>? rounds,
    String? book,
  }) {
    return EvidenceState(
      phase: phase ?? this.phase,
      seed: seed ?? this.seed,
      items: items ?? this.items,
      index: index ?? this.index,
      selectedPassageId: selectedPassageId == _keep
          ? this.selectedPassageId
          : selectedPassageId as String?,
      notice: notice == _keep ? this.notice : notice as String?,
      pending: pending == _keep ? this.pending : pending as EvidenceOutcome?,
      sessionXp: sessionXp ?? this.sessionXp,
      rounds: rounds ?? this.rounds,
      book: book ?? this.book,
    );
  }

  Map<String, Object?> toJson() => {
    'phase': phase.name,
    'seed': seed,
    'questionIds': [for (final item in items) item.id],
    'index': index,
    'selectedPassageId': selectedPassageId,
    'notice': notice,
    'pending': pending?.toJson(),
    'sessionXp': sessionXp,
    'rounds': [for (final round in rounds) round.toJson()],
    'book': book,
  };

  static EvidenceState? fromJson(FindTheEvidencePack pack, Map<String, Object?> json) {
    final items = <EvidenceItem>[];
    for (final id in json['questionIds'] as List<Object?>) {
      final item = pack.tryById(id as String);
      if (item == null || item.withdrawn) continue;
      items.add(item);
    }
    if (items.isEmpty) return null;
    final pending = json['pending'];
    return EvidenceState(
      phase: json['phase'] == 'complete' ? EvidencePhase.complete : EvidencePhase.playing,
      seed: json['seed'] as int,
      items: items,
      index: (json['index'] as int).clamp(0, items.length),
      selectedPassageId: json['selectedPassageId'] as String?,
      notice: json['notice'] as String?,
      pending: pending is Map<String, Object?> ? EvidenceOutcome.fromJson(pending) : null,
      sessionXp: json['sessionXp'] as int,
      rounds: [
        for (final round in json['rounds'] as List<Object?>)
          EvidenceRound.fromJson(round as Map<String, Object?>),
      ],
      book: json['book'] as String?,
    );
  }
}

const _keep = Object();

class FindTheEvidenceSession {
  FindTheEvidenceSession({required this.pack, required this.store});

  final FindTheEvidencePack pack;
  final ProgressStore store;
  EvidenceState state = EvidenceState.idle();
  bool retainCheckpoint = true;

  Future<void> startNew({String? book}) async {
    retainCheckpoint = true;
    final seed = await store.takeNamedSeed(findTheEvidenceGameId);
    state = EvidenceState(
      phase: EvidencePhase.playing,
      seed: seed,
      items: evidenceSessionForSeed(pack, seed, book: book),
      index: 0,
      selectedPassageId: null,
      notice: null,
      pending: null,
      sessionXp: 0,
      rounds: const [],
      book: book,
    );
    await _persist();
  }

  Future<bool> startReview(List<String> questionIds, {String? book}) async {
    final items = <EvidenceItem>[];
    for (final id in questionIds) {
      final item = pack.tryById(id);
      if (item == null || item.withdrawn) continue;
      items.add(item);
    }
    if (items.isEmpty) return false;
    retainCheckpoint = true;
    final seed = await store.takeNamedSeed('$findTheEvidenceGameId-review');
    state = EvidenceState(
      phase: EvidencePhase.playing,
      seed: seed,
      items: items,
      index: 0,
      selectedPassageId: null,
      notice: null,
      pending: null,
      sessionXp: 0,
      rounds: const [],
      book: book,
    );
    await _persist();
    return true;
  }

  void beginPlaylist(EvidenceItem item, {required int seed}) {
    retainCheckpoint = false;
    state = EvidenceState(
      phase: EvidencePhase.playing,
      seed: seed,
      items: [item],
      index: 0,
      selectedPassageId: null,
      notice: null,
      pending: null,
      sessionXp: 0,
      rounds: const [],
    );
  }

  Future<bool> resume() async {
    final raw = await store.loadGameCheckpoint(findTheEvidenceGameId);
    if (raw == null) return false;
    final restored = EvidenceState.fromJson(pack, jsonDecode(raw) as Map<String, Object?>);
    if (restored == null) {
      await store.clearGameCheckpoint(findTheEvidenceGameId);
      state = EvidenceState.idle();
      return false;
    }
    state = restored;
    return state.phase != EvidencePhase.idle;
  }

  void select(String passageId) {
    final item = state.current;
    if (item == null || state.pending != null) return;
    if (!item.passages.any((passage) => passage.passageId == passageId)) return;
    state = state.copyWith(selectedPassageId: passageId, notice: null);
  }

  Future<void> submit() async {
    final item = state.current;
    if (item == null || state.pending != null) return;
    final selected = state.selectedPassageId;
    if (selected == null) {
      state = state.copyWith(notice: 'Choose a passage to continue.');
      return;
    }
    final correct = evidenceMatches(item, selected);
    final earned = xpForEvidence(correct: correct);
    final decision = await store.awardXp(
      questionId: item.id,
      xp: earned,
      seed: state.seed,
      mode: 'find-the-evidence',
    );
    await store.recordAttempt(
      questionId: item.id,
      gameId: findTheEvidenceGameId,
      correct: correct,
      hintUsed: false,
    );
    await store.recordPlay(gameId: findTheEvidenceGameId, xp: decision.granted);
    state = state.copyWith(
      pending: EvidenceOutcome(
        correct: correct,
        xpEarned: earned,
        xpGranted: decision.granted,
        duplicate: decision.duplicate,
        selectedPassageId: selected,
      ),
      notice: null,
      sessionXp: state.sessionXp + decision.granted,
    );
    await _persist();
  }

  Future<void> continueRound() async {
    final item = state.current;
    final pending = state.pending;
    if (item == null || pending == null) return;
    final rounds = [
      ...state.rounds,
      EvidenceRound(
        questionId: item.id,
        claim: item.claim,
        correct: pending.correct,
        xpGranted: pending.xpGranted,
        duplicate: pending.duplicate,
        hintUsed: false,
        reference: item.correct.reference,
      ),
    ];
    final next = state.index + 1;
    final done = next >= state.items.length;
    state = state.copyWith(
      rounds: rounds,
      index: next,
      phase: done ? EvidencePhase.complete : EvidencePhase.playing,
      selectedPassageId: null,
      notice: null,
      pending: null,
    );
    await _persist();
  }

  Future<void> pause() => _persist();

  Future<void> _persist() async {
    if (!retainCheckpoint || state.phase == EvidencePhase.idle) return;
    await store.saveGameCheckpoint(findTheEvidenceGameId, jsonEncode(state.toJson()));
  }
}

class FindTheEvidenceController extends Notifier<EvidenceState> {
  FindTheEvidenceSession? _session;

  FindTheEvidenceSession get _live {
    return _session ??= FindTheEvidenceSession(
      pack: ref.read(evidencePackProvider),
      store: ref.read(progressStoreProvider),
    );
  }

  @override
  EvidenceState build() => EvidenceState.idle();

  Future<void> startNew({String? book}) async {
    await _live.startNew(book: book);
    state = _live.state;
    ref.invalidate(homeSnapshotProvider);
  }

  Future<bool> startReview(List<String> questionIds, {String? book}) async {
    final started = await _live.startReview(questionIds, book: book);
    state = _live.state;
    if (started) ref.invalidate(homeSnapshotProvider);
    return started;
  }

  void beginPlaylist(EvidenceItem item, {required int seed}) {
    _live.beginPlaylist(item, seed: seed);
    state = _live.state;
  }

  Future<bool> resume() async {
    final restored = await _live.resume();
    state = _live.state;
    return restored;
  }

  void select(String passageId) {
    _live.select(passageId);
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

final findTheEvidenceControllerProvider = NotifierProvider<FindTheEvidenceController, EvidenceState>(
  FindTheEvidenceController.new,
);
