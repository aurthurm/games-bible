import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../progress/progress_store.dart';
import '../domain/fsrs.dart';
import '../domain/verse_scramble.dart';

enum ScramblePhase { idle, playing, complete }

class ScrambleOutcome {
  const ScrambleOutcome({
    required this.correct,
    required this.xpEarned,
    required this.xpGranted,
    required this.duplicate,
  });

  final bool correct;
  final int xpEarned;
  final int xpGranted;
  final bool duplicate;

  Map<String, Object?> toJson() => {
    'correct': correct,
    'xpEarned': xpEarned,
    'xpGranted': xpGranted,
    'duplicate': duplicate,
  };

  factory ScrambleOutcome.fromJson(Map<String, Object?> json) {
    return ScrambleOutcome(
      correct: json['correct'] as bool,
      xpEarned: json['xpEarned'] as int,
      xpGranted: json['xpGranted'] as int,
      duplicate: json['duplicate'] as bool,
    );
  }
}

class ScrambleRound {
  const ScrambleRound({
    required this.questionId,
    required this.reference,
    required this.correct,
    required this.xpGranted,
    required this.duplicate,
    this.hintUsed = false,
  });

  final String questionId;
  final String reference;
  final bool correct;
  final int xpGranted;
  final bool duplicate;
  final bool hintUsed;

  Map<String, Object?> toJson() => {
    'questionId': questionId,
    'reference': reference,
    'correct': correct,
    'xpGranted': xpGranted,
    'duplicate': duplicate,
    'hintUsed': hintUsed,
  };

  factory ScrambleRound.fromJson(Map<String, Object?> json) {
    return ScrambleRound(
      questionId: json['questionId'] as String,
      reference: json['reference'] as String,
      correct: json['correct'] as bool,
      xpGranted: json['xpGranted'] as int,
      duplicate: json['duplicate'] as bool,
      hintUsed: json['hintUsed'] as bool? ?? false,
    );
  }
}

class ScrambleState {
  const ScrambleState({
    required this.phase,
    required this.seed,
    required this.verses,
    required this.index,
    required this.bankIds,
    required this.answerIds,
    required this.hintUsed,
    required this.notice,
    required this.pending,
    required this.sessionXp,
    required this.rounds,
    this.book,
  });

  factory ScrambleState.idle() {
    return const ScrambleState(
      phase: ScramblePhase.idle,
      seed: 0,
      verses: [],
      index: 0,
      bankIds: [],
      answerIds: [],
      hintUsed: false,
      notice: null,
      pending: null,
      sessionXp: 0,
      rounds: [],
    );
  }

  final ScramblePhase phase;
  final int seed;
  final List<ScrambleVerse> verses;
  final int index;
  final List<String> bankIds;
  final List<String> answerIds;
  final bool hintUsed;
  final String? notice;
  final ScrambleOutcome? pending;
  final int sessionXp;
  final List<ScrambleRound> rounds;
  final String? book;

  ScrambleVerse? get current {
    if (phase != ScramblePhase.playing || index < 0 || index >= verses.length) return null;
    return verses[index];
  }

  ScrambleState copyWith({
    ScramblePhase? phase,
    int? seed,
    List<ScrambleVerse>? verses,
    int? index,
    List<String>? bankIds,
    List<String>? answerIds,
    bool? hintUsed,
    Object? notice = _keep,
    Object? pending = _keep,
    int? sessionXp,
    List<ScrambleRound>? rounds,
    String? book,
  }) {
    return ScrambleState(
      phase: phase ?? this.phase,
      seed: seed ?? this.seed,
      verses: verses ?? this.verses,
      index: index ?? this.index,
      bankIds: bankIds ?? this.bankIds,
      answerIds: answerIds ?? this.answerIds,
      hintUsed: hintUsed ?? this.hintUsed,
      notice: notice == _keep ? this.notice : notice as String?,
      pending: pending == _keep ? this.pending : pending as ScrambleOutcome?,
      sessionXp: sessionXp ?? this.sessionXp,
      rounds: rounds ?? this.rounds,
      book: book ?? this.book,
    );
  }

  Map<String, Object?> toJson() => {
    'phase': phase.name,
    'seed': seed,
    'questionIds': [for (final verse in verses) verse.id],
    'index': index,
    'bankIds': bankIds,
    'answerIds': answerIds,
    'hintUsed': hintUsed,
    'notice': notice,
    'pending': pending?.toJson(),
    'sessionXp': sessionXp,
    'rounds': [for (final round in rounds) round.toJson()],
    'book': book,
  };

  static ScrambleState? fromJson(VerseScramblePack pack, Map<String, Object?> json) {
    final verses = <ScrambleVerse>[];
    for (final id in json['questionIds'] as List<Object?>) {
      final verse = pack.tryById(id as String);
      if (verse == null || verse.withdrawn) continue;
      verses.add(verse);
    }
    if (verses.isEmpty) return null;
    final pending = json['pending'];
    return ScrambleState(
      phase: json['phase'] == 'complete' ? ScramblePhase.complete : ScramblePhase.playing,
      seed: json['seed'] as int,
      verses: verses,
      index: (json['index'] as int).clamp(0, verses.length),
      bankIds: [for (final id in json['bankIds'] as List<Object?>) id as String],
      answerIds: [for (final id in json['answerIds'] as List<Object?>) id as String],
      hintUsed: json['hintUsed'] as bool,
      notice: json['notice'] as String?,
      pending: pending is Map<String, Object?> ? ScrambleOutcome.fromJson(pending) : null,
      sessionXp: json['sessionXp'] as int,
      rounds: [
        for (final round in json['rounds'] as List<Object?>)
          ScrambleRound.fromJson(round as Map<String, Object?>),
      ],
      book: json['book'] as String?,
    );
  }
}

const _keep = Object();

class VerseScrambleSession {
  VerseScrambleSession({required this.pack, required this.store});

  final VerseScramblePack pack;
  final ProgressStore store;
  ScrambleState state = ScrambleState.idle();
  bool retainCheckpoint = true;

  Future<void> startNew({String? book}) async {
    retainCheckpoint = true;
    final seed = await store.takeNamedSeed(verseScrambleGameId);
    final verses = scrambleSessionForSeed(pack, seed, book: book);
    state = _fresh(seed: seed, verses: verses, sessionXp: 0, rounds: const [], book: book);
    await _persist();
  }

  Future<bool> startReview(List<String> questionIds, {String? book}) async {
    final verses = <ScrambleVerse>[];
    for (final id in questionIds) {
      final verse = pack.tryById(id);
      if (verse == null || verse.withdrawn) continue;
      verses.add(verse);
    }
    if (verses.isEmpty) return false;
    retainCheckpoint = true;
    final seed = await store.takeNamedSeed('$verseScrambleGameId-review');
    state = _fresh(seed: seed, verses: verses, sessionXp: 0, rounds: const [], book: book);
    await _persist();
    return true;
  }

  void beginPlaylist(ScrambleVerse verse, {required int seed}) {
    retainCheckpoint = false;
    state = _fresh(seed: seed, verses: [verse], sessionXp: 0, rounds: const [], book: null);
  }

  Future<bool> resume() async {
    final raw = await store.loadGameCheckpoint(verseScrambleGameId);
    if (raw == null) return false;
    final restored = ScrambleState.fromJson(pack, jsonDecode(raw) as Map<String, Object?>);
    if (restored == null) {
      await store.clearGameCheckpoint(verseScrambleGameId);
      state = ScrambleState.idle();
      return false;
    }
    state = restored;
    return state.phase != ScramblePhase.idle;
  }

  void moveToAnswer(String id) {
    final verse = state.current;
    if (verse == null || state.pending != null || !state.bankIds.contains(id)) return;
    state = state.copyWith(
      bankIds: [for (final tile in state.bankIds) if (tile != id) tile],
      answerIds: [...state.answerIds, id],
      notice: null,
    );
  }

  void moveToBank(String id) {
    if (state.current == null || state.pending != null || !state.answerIds.contains(id)) return;
    state = state.copyWith(
      answerIds: [for (final tile in state.answerIds) if (tile != id) tile],
      bankIds: [...state.bankIds, id],
      notice: null,
    );
  }

  Future<void> useHint() async {
    final verse = state.current;
    if (verse == null || state.pending != null || state.hintUsed) return;
    final placed = hintedPlacement(verse: verse, answerIds: state.answerIds);
    final placedSet = placed.toSet();
    state = state.copyWith(
      answerIds: placed,
      bankIds: [for (final token in verse.tokens) if (!placedSet.contains(token.id)) token.id],
      hintUsed: true,
      notice: null,
    );
    await _persist();
  }

  Future<void> submit() async {
    final verse = state.current;
    if (verse == null || state.pending != null) return;
    if (state.answerIds.length != verse.tokens.length) {
      state = state.copyWith(notice: 'Place every tile before submitting.');
      return;
    }
    final correct = orderMatches(verse, state.answerIds);
    final earned = xpForScramble(correct: correct, hintUsed: state.hintUsed);
    final decision = await store.awardXp(
      questionId: verse.id,
      xp: earned,
      seed: state.seed,
      mode: 'verse-scramble',
    );
    await store.recordAttempt(
      questionId: verse.id,
      gameId: verseScrambleGameId,
      correct: correct,
      hintUsed: state.hintUsed,
    );
    await store.recordPlay(gameId: verseScrambleGameId, xp: decision.granted);
    await store.recordMemoryReview(
      verseId: verse.verseId,
      rating: memoryRating(correct: correct, hintUsed: state.hintUsed),
    );
    state = state.copyWith(
      pending: ScrambleOutcome(
        correct: correct,
        xpEarned: earned,
        xpGranted: decision.granted,
        duplicate: decision.duplicate,
      ),
      notice: null,
      sessionXp: state.sessionXp + decision.granted,
    );
    await _persist();
  }

  Future<void> continueRound() async {
    final verse = state.current;
    final pending = state.pending;
    if (verse == null || pending == null) return;
    final rounds = [
      ...state.rounds,
      ScrambleRound(
        questionId: verse.id,
        reference: verse.reference,
        correct: pending.correct,
        xpGranted: pending.xpGranted,
        duplicate: pending.duplicate,
        hintUsed: state.hintUsed,
      ),
    ];
    final next = state.index + 1;
    if (next >= state.verses.length) {
      state = state.copyWith(
        rounds: rounds,
        index: next,
        phase: ScramblePhase.complete,
        pending: null,
        notice: null,
      );
    } else {
      state = _fresh(
        seed: state.seed,
        verses: state.verses,
        index: next,
        sessionXp: state.sessionXp,
        rounds: rounds,
        book: state.book,
      );
    }
    await _persist();
  }

  Future<void> pause() => _persist();

  ScrambleState _fresh({
    required int seed,
    required List<ScrambleVerse> verses,
    int index = 0,
    required int sessionXp,
    required List<ScrambleRound> rounds,
    String? book,
  }) {
    final verse = verses[index];
    return ScrambleState(
      phase: ScramblePhase.playing,
      seed: seed,
      verses: verses,
      index: index,
      bankIds: scrambledIds(verse, seed),
      answerIds: const [],
      hintUsed: false,
      notice: null,
      pending: null,
      sessionXp: sessionXp,
      rounds: rounds,
      book: book,
    );
  }

  Future<void> _persist() async {
    if (!retainCheckpoint || state.phase == ScramblePhase.idle) return;
    await store.saveGameCheckpoint(verseScrambleGameId, jsonEncode(state.toJson()));
  }
}

class VerseScrambleController extends Notifier<ScrambleState> {
  VerseScrambleSession? _session;

  VerseScrambleSession get _live {
    return _session ??= VerseScrambleSession(
      pack: ref.read(scramblePackProvider),
      store: ref.read(progressStoreProvider),
    );
  }

  @override
  ScrambleState build() => ScrambleState.idle();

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

  void beginPlaylist(ScrambleVerse verse, {required int seed}) {
    _live.beginPlaylist(verse, seed: seed);
    state = _live.state;
  }

  Future<bool> resume() async {
    final restored = await _live.resume();
    state = _live.state;
    return restored;
  }

  void moveToAnswer(String id) {
    _live.moveToAnswer(id);
    state = _live.state;
  }

  void moveToBank(String id) {
    _live.moveToBank(id);
    state = _live.state;
  }

  Future<void> useHint() async {
    await _live.useHint();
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

final verseScrambleControllerProvider = NotifierProvider<VerseScrambleController, ScrambleState>(
  VerseScrambleController.new,
);
