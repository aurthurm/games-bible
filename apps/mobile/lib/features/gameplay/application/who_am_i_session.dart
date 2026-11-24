import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../progress/progress_store.dart';
import '../domain/who_am_i.dart';

enum WhoPhase { idle, playing, complete }

class WhoOutcome {
  const WhoOutcome({
    required this.correct,
    required this.xpEarned,
    required this.xpGranted,
    required this.duplicate,
    required this.cluesUsed,
  });

  final bool correct;
  final int xpEarned;
  final int xpGranted;
  final bool duplicate;
  final int cluesUsed;

  Map<String, Object?> toJson() => {
    'correct': correct,
    'xpEarned': xpEarned,
    'xpGranted': xpGranted,
    'duplicate': duplicate,
    'cluesUsed': cluesUsed,
  };

  factory WhoOutcome.fromJson(Map<String, Object?> json) {
    return WhoOutcome(
      correct: json['correct'] as bool,
      xpEarned: json['xpEarned'] as int,
      xpGranted: json['xpGranted'] as int,
      duplicate: json['duplicate'] as bool,
      cluesUsed: json['cluesUsed'] as int,
    );
  }
}

class WhoRound {
  const WhoRound({
    required this.questionId,
    required this.identity,
    required this.correct,
    required this.xpGranted,
    required this.duplicate,
    this.hintUsed = false,
    this.reference = '',
  });

  final String questionId;
  final String identity;
  final bool correct;
  final int xpGranted;
  final bool duplicate;
  final bool hintUsed;
  final String reference;

  String get verse => reference.isEmpty ? identity : reference;

  Map<String, Object?> toJson() => {
    'questionId': questionId,
    'identity': identity,
    'correct': correct,
    'xpGranted': xpGranted,
    'duplicate': duplicate,
    'hintUsed': hintUsed,
    'reference': reference,
  };

  factory WhoRound.fromJson(Map<String, Object?> json) {
    return WhoRound(
      questionId: json['questionId'] as String,
      identity: json['identity'] as String,
      correct: json['correct'] as bool,
      xpGranted: json['xpGranted'] as int,
      duplicate: json['duplicate'] as bool,
      hintUsed: json['hintUsed'] as bool? ?? false,
      reference: json['reference'] as String? ?? '',
    );
  }
}

class WhoAmIState {
  const WhoAmIState({
    required this.phase,
    required this.seed,
    required this.questions,
    required this.index,
    required this.cluesRevealed,
    required this.guessesLeft,
    required this.draft,
    required this.notice,
    required this.pending,
    required this.sessionXp,
    required this.rounds,
    this.book,
  });

  factory WhoAmIState.idle() {
    return const WhoAmIState(
      phase: WhoPhase.idle,
      seed: 0,
      questions: [],
      index: 0,
      cluesRevealed: 1,
      guessesLeft: whoAmIMaxGuesses,
      draft: '',
      notice: null,
      pending: null,
      sessionXp: 0,
      rounds: [],
    );
  }

  final WhoPhase phase;
  final int seed;
  final List<WhoQuestion> questions;
  final int index;
  final int cluesRevealed;
  final int guessesLeft;
  final String draft;
  final String? notice;
  final WhoOutcome? pending;
  final int sessionXp;
  final List<WhoRound> rounds;
  final String? book;

  WhoQuestion? get current {
    if (phase != WhoPhase.playing || index < 0 || index >= questions.length) return null;
    return questions[index];
  }

  bool get resumable => phase == WhoPhase.playing || (phase == WhoPhase.complete && rounds.isNotEmpty);

  WhoAmIState copyWith({
    WhoPhase? phase,
    int? seed,
    List<WhoQuestion>? questions,
    int? index,
    int? cluesRevealed,
    int? guessesLeft,
    String? draft,
    Object? notice = _keep,
    Object? pending = _keep,
    int? sessionXp,
    List<WhoRound>? rounds,
    String? book,
  }) {
    return WhoAmIState(
      phase: phase ?? this.phase,
      seed: seed ?? this.seed,
      questions: questions ?? this.questions,
      index: index ?? this.index,
      cluesRevealed: cluesRevealed ?? this.cluesRevealed,
      guessesLeft: guessesLeft ?? this.guessesLeft,
      draft: draft ?? this.draft,
      notice: notice == _keep ? this.notice : notice as String?,
      pending: pending == _keep ? this.pending : pending as WhoOutcome?,
      sessionXp: sessionXp ?? this.sessionXp,
      rounds: rounds ?? this.rounds,
      book: book ?? this.book,
    );
  }

  Map<String, Object?> toJson() => {
    'phase': phase.name,
    'seed': seed,
    'questionIds': [for (final question in questions) question.id],
    'index': index,
    'cluesRevealed': cluesRevealed,
    'guessesLeft': guessesLeft,
    'draft': draft,
    'notice': notice,
    'pending': pending?.toJson(),
    'sessionXp': sessionXp,
    'rounds': [for (final round in rounds) round.toJson()],
    'book': book,
  };

  static WhoAmIState? fromJson(WhoAmIPack pack, Map<String, Object?> json) {
    final questions = <WhoQuestion>[];
    for (final id in json['questionIds'] as List<Object?>) {
      final question = pack.tryById(id as String);
      if (question == null || question.withdrawn) continue;
      questions.add(question);
    }
    if (questions.isEmpty) return null;
    final pending = json['pending'];
    final phaseName = json['phase'] as String;
    return WhoAmIState(
      phase: phaseName == 'complete' ? WhoPhase.complete : WhoPhase.playing,
      seed: json['seed'] as int,
      questions: questions,
      index: (json['index'] as int).clamp(0, questions.length),
      cluesRevealed: json['cluesRevealed'] as int,
      guessesLeft: json['guessesLeft'] as int,
      draft: json['draft'] as String? ?? '',
      notice: json['notice'] as String?,
      pending: pending is Map<String, Object?> ? WhoOutcome.fromJson(pending) : null,
      sessionXp: json['sessionXp'] as int,
      rounds: [
        for (final round in json['rounds'] as List<Object?>)
          WhoRound.fromJson(round as Map<String, Object?>),
      ],
      book: json['book'] as String?,
    );
  }
}

const _keep = Object();

class WhoAmISession {
  WhoAmISession({required this.pack, required this.store});

  final WhoAmIPack pack;
  final ProgressStore store;
  WhoAmIState state = WhoAmIState.idle();
  bool retainCheckpoint = true;

  Future<void> startNew({String? book}) async {
    retainCheckpoint = true;
    final seed = await store.takeNamedSeed(whoAmIGameId);
    state = WhoAmIState(
      phase: WhoPhase.playing,
      seed: seed,
      questions: whoSessionForSeed(pack, seed, book: book),
      index: 0,
      cluesRevealed: 1,
      guessesLeft: whoAmIMaxGuesses,
      draft: '',
      notice: null,
      pending: null,
      sessionXp: 0,
      rounds: const [],
      book: book,
    );
    await _persist();
  }

  Future<bool> startReview(List<String> questionIds, {String? book}) async {
    final questions = <WhoQuestion>[];
    for (final id in questionIds) {
      final question = pack.tryById(id);
      if (question == null || question.withdrawn) continue;
      questions.add(question);
    }
    if (questions.isEmpty) return false;
    retainCheckpoint = true;
    final seed = await store.takeNamedSeed('$whoAmIGameId-review');
    state = WhoAmIState(
      phase: WhoPhase.playing,
      seed: seed,
      questions: questions,
      index: 0,
      cluesRevealed: 1,
      guessesLeft: whoAmIMaxGuesses,
      draft: '',
      notice: null,
      pending: null,
      sessionXp: 0,
      rounds: const [],
      book: book,
    );
    await _persist();
    return true;
  }

  void beginPlaylist(WhoQuestion question, {required int seed}) {
    retainCheckpoint = false;
    state = WhoAmIState(
      phase: WhoPhase.playing,
      seed: seed,
      questions: [question],
      index: 0,
      cluesRevealed: 1,
      guessesLeft: whoAmIMaxGuesses,
      draft: '',
      notice: null,
      pending: null,
      sessionXp: 0,
      rounds: const [],
    );
  }

  Future<bool> resume() async {
    final raw = await store.loadGameCheckpoint(whoAmIGameId);
    if (raw == null) return false;
    final restored = WhoAmIState.fromJson(pack, jsonDecode(raw) as Map<String, Object?>);
    if (restored == null) {
      await store.clearGameCheckpoint(whoAmIGameId);
      state = WhoAmIState.idle();
      return false;
    }
    state = restored;
    return state.phase != WhoPhase.idle;
  }

  void setDraft(String value) {
    if (state.current == null || state.pending != null) return;
    state = state.copyWith(draft: value, notice: null);
  }

  Future<void> nextClue() async {
    final question = state.current;
    if (question == null || state.pending != null) return;
    if (state.cluesRevealed >= question.clues.length) return;
    state = state.copyWith(cluesRevealed: state.cluesRevealed + 1, notice: null);
    await _persist();
  }

  Future<void> submit() async {
    final question = state.current;
    if (question == null || state.pending != null) return;
    if (state.draft.trim().isEmpty) {
      state = state.copyWith(notice: 'Type a name to continue.');
      return;
    }
    if (nameMatches(question, state.draft)) {
      final earned = xpForWhoAmI(correct: true, cluesRevealed: state.cluesRevealed);
      final decision = await store.awardXp(
        questionId: question.id,
        xp: earned,
        seed: state.seed,
        mode: 'who-am-i',
      );
      await store.recordAttempt(
        questionId: question.id,
        gameId: whoAmIGameId,
        correct: true,
        hintUsed: state.cluesRevealed > 1,
      );
      await store.recordPlay(gameId: whoAmIGameId, xp: decision.granted);
      state = state.copyWith(
        pending: WhoOutcome(
          correct: true,
          xpEarned: earned,
          xpGranted: decision.granted,
          duplicate: decision.duplicate,
          cluesUsed: state.cluesRevealed,
        ),
        notice: null,
        sessionXp: state.sessionXp + decision.granted,
      );
      await _persist();
      return;
    }
    final left = state.guessesLeft - 1;
    if (left <= 0) {
      await store.recordAttempt(
        questionId: question.id,
        gameId: whoAmIGameId,
        correct: false,
        hintUsed: state.cluesRevealed > 1,
      );
      await store.recordPlay(gameId: whoAmIGameId, xp: 0);
      state = state.copyWith(
        guessesLeft: 0,
        pending: WhoOutcome(
          correct: false,
          xpEarned: 0,
          xpGranted: 0,
          duplicate: false,
          cluesUsed: state.cluesRevealed,
        ),
        notice: null,
      );
      await _persist();
      return;
    }
    state = state.copyWith(
      guessesLeft: left,
      draft: '',
      notice: 'Not this name. $left ${left == 1 ? 'guess' : 'guesses'} left.',
    );
    await _persist();
  }

  Future<void> continueRound() async {
    final question = state.current;
    final pending = state.pending;
    if (question == null || pending == null) return;
    final rounds = [
      ...state.rounds,
      WhoRound(
        questionId: question.id,
        identity: question.identity,
        correct: pending.correct,
        xpGranted: pending.xpGranted,
        duplicate: pending.duplicate,
        hintUsed: pending.cluesUsed > 1,
        reference: question.clues.first.reference,
      ),
    ];
    final next = state.index + 1;
    final done = next >= state.questions.length;
    state = state.copyWith(
      rounds: rounds,
      index: next,
      phase: done ? WhoPhase.complete : WhoPhase.playing,
      cluesRevealed: 1,
      guessesLeft: whoAmIMaxGuesses,
      draft: '',
      notice: null,
      pending: null,
    );
    await _persist();
  }

  Future<void> pause() => _persist();

  Future<void> _persist() async {
    if (!retainCheckpoint || state.phase == WhoPhase.idle) return;
    await store.saveGameCheckpoint(whoAmIGameId, jsonEncode(state.toJson()));
  }
}

class WhoAmIController extends Notifier<WhoAmIState> {
  WhoAmISession? _session;

  WhoAmISession get _live {
    return _session ??= WhoAmISession(
      pack: ref.read(whoPackProvider),
      store: ref.read(progressStoreProvider),
    );
  }

  @override
  WhoAmIState build() => WhoAmIState.idle();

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

  void beginPlaylist(WhoQuestion question, {required int seed}) {
    _live.beginPlaylist(question, seed: seed);
    state = _live.state;
  }

  Future<bool> resume() async {
    final restored = await _live.resume();
    state = _live.state;
    return restored;
  }

  void setDraft(String value) {
    _live.setDraft(value);
    state = _live.state;
  }

  Future<void> nextClue() async {
    await _live.nextClue();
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

final whoAmIControllerProvider = NotifierProvider<WhoAmIController, WhoAmIState>(
  WhoAmIController.new,
);
