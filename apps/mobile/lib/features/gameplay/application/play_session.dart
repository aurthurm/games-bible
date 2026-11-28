import '../../progress/progress_store.dart';
import '../domain/finish_the_verse.dart';
import '../domain/fsrs.dart';

enum PlayPhase { idle, playing, complete }

class PlayViewState {
  const PlayViewState({
    required this.phase,
    required this.seed,
    required this.exactMemory,
    required this.questions,
    required this.index,
    required this.hintUsed,
    required this.responses,
    required this.pending,
    required this.sessionXp,
    required this.rounds,
    required this.validationMessage,
    this.book,
  });

  factory PlayViewState.idle() {
    return const PlayViewState(
      phase: PlayPhase.idle,
      seed: 0,
      exactMemory: false,
      questions: [],
      index: 0,
      hintUsed: false,
      responses: {},
      pending: null,
      sessionXp: 0,
      rounds: [],
      validationMessage: null,
    );
  }

  final PlayPhase phase;
  final int seed;
  final bool exactMemory;
  final List<VerseQuestion> questions;
  final int index;
  final bool hintUsed;
  final Map<int, String> responses;
  final AttemptOutcome? pending;
  final int sessionXp;
  final List<RoundResult> rounds;
  final String? validationMessage;
  final String? book;

  VerseQuestion? get current {
    if (phase != PlayPhase.playing || index < 0 || index >= questions.length) {
      return null;
    }
    return questions[index];
  }

  PlayViewState copyWith({
    PlayPhase? phase,
    int? seed,
    bool? exactMemory,
    List<VerseQuestion>? questions,
    int? index,
    bool? hintUsed,
    Map<int, String>? responses,
    Object? pending = _keep,
    int? sessionXp,
    List<RoundResult>? rounds,
    Object? validationMessage = _keep,
    String? book,
  }) {
    return PlayViewState(
      phase: phase ?? this.phase,
      seed: seed ?? this.seed,
      exactMemory: exactMemory ?? this.exactMemory,
      questions: questions ?? this.questions,
      index: index ?? this.index,
      hintUsed: hintUsed ?? this.hintUsed,
      responses: responses ?? this.responses,
      pending: pending == _keep ? this.pending : pending as AttemptOutcome?,
      sessionXp: sessionXp ?? this.sessionXp,
      rounds: rounds ?? this.rounds,
      validationMessage: validationMessage == _keep
          ? this.validationMessage
          : validationMessage as String?,
      book: book ?? this.book,
    );
  }
}

const _keep = Object();

class PlaySession {
  PlaySession({required this.pack, required this.store});

  final FinishTheVersePack pack;
  final ProgressStore store;
  PlayViewState state = PlayViewState.idle();
  bool retainCheckpoint = true;

  Future<void> startNew({required bool exactMemory, String? book}) async {
    retainCheckpoint = true;
    final seed = await store.takeNextSeed();
    final questions = sessionForSeed(pack, seed, book: book);
    state = PlayViewState(
      phase: PlayPhase.playing,
      seed: seed,
      exactMemory: exactMemory,
      questions: questions,
      index: 0,
      hintUsed: false,
      responses: const {},
      pending: null,
      sessionXp: 0,
      rounds: const [],
      validationMessage: null,
      book: book,
    );
    await _persist();
  }

  Future<bool> startReview(List<String> questionIds, {String? book}) async {
    final questions = <VerseQuestion>[];
    for (final id in questionIds) {
      final question = pack.tryById(id);
      if (question == null || question.withdrawn) continue;
      questions.add(question);
    }
    if (questions.isEmpty) return false;
    retainCheckpoint = true;
    final seed = await store.takeNamedSeed('$finishTheVerseGameId-review');
    state = PlayViewState(
      phase: PlayPhase.playing,
      seed: seed,
      exactMemory: false,
      questions: questions,
      index: 0,
      hintUsed: false,
      responses: const {},
      pending: null,
      sessionXp: 0,
      rounds: const [],
      validationMessage: null,
      book: book,
    );
    await _persist();
    return true;
  }

  void beginPlaylist(VerseQuestion question, {required int seed}) {
    retainCheckpoint = false;
    state = PlayViewState(
      phase: PlayPhase.playing,
      seed: seed,
      exactMemory: false,
      questions: [question],
      index: 0,
      hintUsed: false,
      responses: const {},
      pending: null,
      sessionXp: 0,
      rounds: const [],
      validationMessage: null,
    );
  }

  Future<bool> resume() async {
    final saved = await store.loadCheckpoint();
    if (saved == null) return false;
    final questions = <VerseQuestion>[];
    for (final id in saved.questionIds) {
      final question = pack.tryById(id);
      if (question == null || question.withdrawn) continue;
      questions.add(question);
    }
    if (questions.isEmpty) {
      await store.clearCheckpoint();
      state = PlayViewState.idle();
      return false;
    }
    final index = saved.index.clamp(0, questions.length);
    final complete = saved.completed || index >= questions.length;
    state = PlayViewState(
      phase: complete ? PlayPhase.complete : PlayPhase.playing,
      seed: saved.seed,
      exactMemory: saved.exactMemory,
      questions: questions,
      index: index,
      hintUsed: saved.hintUsed,
      responses: saved.responses,
      pending: saved.pending,
      sessionXp: saved.sessionXp,
      rounds: saved.rounds,
      validationMessage: null,
      book: saved.book,
    );
    return true;
  }

  Future<void> useHint() async {
    final question = state.current;
    if (question == null || state.hintUsed || state.pending != null) return;
    final responses = Map<int, String>.from(state.responses);
    if (question.kind == PromptKind.selectMultiple) {
      final first = question.blanks.first;
      responses[first.index] = first.answer;
    }
    if (question.kind == PromptKind.selectOne) {
      final blank = question.blanks.single;
      final kept = hintOptions(blank).toSet();
      final selected = responses[blank.index];
      if (selected != null && !kept.contains(selected)) {
        responses.remove(blank.index);
      }
    }
    state = state.copyWith(hintUsed: true, responses: responses, validationMessage: null);
    await _persist();
  }

  void selectOption(int blankIndex, String option) {
    final question = state.current;
    if (question == null || state.pending != null) return;
    if (question.kind == PromptKind.selectMultiple &&
        state.hintUsed &&
        blankIndex == question.blanks.first.index) {
      return;
    }
    final responses = Map<int, String>.from(state.responses);
    responses[blankIndex] = option;
    state = state.copyWith(responses: responses, validationMessage: null);
  }

  void setTyped(String value) {
    if (state.current == null || state.pending != null) return;
    state = state.copyWith(responses: {0: value}, validationMessage: null);
  }

  Future<void> submit() async {
    final question = state.current;
    if (question == null || state.pending != null) return;
    final grade = gradeQuestion(
      question: question,
      responses: state.responses,
      hintUsed: state.hintUsed,
      exactMemory: state.exactMemory,
    );
    if (!grade.accepted) {
      state = state.copyWith(validationMessage: grade.validationError);
      return;
    }
    final decision = await store.awardXp(
      questionId: question.id,
      xp: grade.xp,
      seed: state.seed,
      mode: state.exactMemory ? 'exact' : 'practice',
    );
    await store.recordAttempt(
      questionId: question.id,
      gameId: finishTheVerseGameId,
      correct: grade.correct,
      hintUsed: state.hintUsed,
    );
    await store.recordPlay(gameId: finishTheVerseGameId, xp: decision.granted);
    await store.recordMemoryReview(
      verseId: question.verseId,
      rating: memoryRating(correct: grade.correct, hintUsed: state.hintUsed),
    );
    state = state.copyWith(
      pending: AttemptOutcome(
        questionId: question.id,
        correct: grade.correct,
        xpEarned: grade.xp,
        xpGranted: decision.granted,
        duplicate: decision.duplicate,
      ),
      validationMessage: null,
      sessionXp: state.sessionXp + decision.granted,
    );
    await _persist();
  }

  Future<void> continueRound() async {
    final question = state.current;
    final pending = state.pending;
    if (question == null || pending == null) return;
    final rounds = [
      ...state.rounds,
      RoundResult(
        questionId: question.id,
        reference: question.reference,
        correct: pending.correct,
        xpGranted: pending.xpGranted,
        duplicate: pending.duplicate,
        hintUsed: state.hintUsed,
      ),
    ];
    final next = state.index + 1;
    final done = next >= state.questions.length;
    state = state.copyWith(
      rounds: rounds,
      index: next,
      phase: done ? PlayPhase.complete : PlayPhase.playing,
      hintUsed: false,
      responses: const {},
      pending: null,
      validationMessage: null,
    );
    await _persist();
  }

  Future<void> pause() => _persist();

  Future<void> _persist() async {
    if (!retainCheckpoint || state.phase == PlayPhase.idle) return;
    await store.saveCheckpoint(
      SessionCheckpoint(
        seed: state.seed,
        exactMemory: state.exactMemory,
        questionIds: [for (final question in state.questions) question.id],
        index: state.index,
        hintUsed: state.hintUsed,
        responses: state.responses,
        pending: state.pending,
        sessionXp: state.sessionXp,
        completed: state.phase == PlayPhase.complete,
        rounds: state.rounds,
        book: state.book,
      ),
    );
  }
}
