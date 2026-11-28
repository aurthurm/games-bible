import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../progress/progress_store.dart';
import '../domain/adaptive_duel.dart';
import '../domain/conversation.dart';
import '../domain/fsrs.dart';
import '../domain/local_round.dart';
import '../domain/party.dart';
import '../domain/scene.dart';
import '../domain/word_search.dart';

/// Seconds one party turn lasts. Tests override it.
final partyTurnSecondsProvider = Provider<int>((ref) => partyTurnSeconds);

/// What the player has done on the current question of a scene, conversation or riddle game.
class LocalMech {
  const LocalMech({this.inspected = const [], this.held = const [], this.asked = const [], this.hints = 0});

  final List<String> inspected;
  final List<String> held;
  final List<String> asked;
  final int hints;

  LocalMech copyWith({List<String>? inspected, List<String>? held, List<String>? asked, int? hints}) {
    return LocalMech(
      inspected: inspected ?? this.inspected,
      held: held ?? this.held,
      asked: asked ?? this.asked,
      hints: hints ?? this.hints,
    );
  }

  Map<String, Object?> toJson() => {'inspected': inspected, 'held': held, 'asked': asked, 'hints': hints};

  factory LocalMech.fromJson(Map<String, Object?> json) {
    List<String> names(String key) => [for (final entry in json[key] as List<Object?>? ?? const []) entry as String];
    return LocalMech(
      inspected: names('inspected'),
      held: names('held'),
      asked: names('asked'),
      hints: json['hints'] as int? ?? 0,
    );
  }
}

class LocalDraft {
  const LocalDraft({this.selected, this.order = const [], this.typed = '', this.spelled = const [], this.path = const []});

  final String? selected;
  final List<String> order;
  final String typed;
  final List<String> spelled;
  final List<String> path;

  Map<String, Object?> toJson() => {
    'selected': selected,
    'order': order,
    'typed': typed,
    'spelled': spelled,
    'path': path,
  };

  factory LocalDraft.fromJson(Map<String, Object?> json) {
    return LocalDraft(
      selected: json['selected'] as String?,
      order: [for (final entry in json['order'] as List<Object?>? ?? const []) entry as String],
      typed: json['typed'] as String? ?? '',
      spelled: [for (final entry in json['spelled'] as List<Object?>? ?? const []) entry as String],
      path: [for (final entry in json['path'] as List<Object?>? ?? const []) entry as String],
    );
  }
}

class LocalMark {
  const LocalMark({required this.itemId, required this.correct, required this.xpGranted, required this.unanswered});

  final String itemId;
  final bool correct;
  final int xpGranted;
  final bool unanswered;

  Map<String, Object?> toJson() => {'itemId': itemId, 'correct': correct, 'xpGranted': xpGranted, 'unanswered': unanswered};

  factory LocalMark.fromJson(Map<String, Object?> json) {
    return LocalMark(
      itemId: json['itemId'] as String,
      correct: json['correct'] as bool,
      xpGranted: json['xpGranted'] as int,
      unanswered: json['unanswered'] as bool? ?? false,
    );
  }
}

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
    this.drafts = const {},
    this.browsing = false,
    this.marks = const [],
    this.reviewed = false,
    this.mech = const LocalMech(),
    this.teams,
    this.duel,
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
  final Map<String, LocalDraft> drafts;
  final bool browsing;
  final List<LocalMark> marks;
  final bool reviewed;
  final LocalMech mech;

  /// Set for party games. Scores are kept for the whole round.
  final LocalTeams? teams;

  /// Set for the adaptive duel: the level dealt and what the bot answers.
  final DuelState? duel;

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
    Map<String, LocalDraft>? drafts,
    bool? browsing,
    List<LocalMark>? marks,
    bool? reviewed,
    LocalMech? mech,
    LocalTeams? teams,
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
      drafts: drafts ?? this.drafts,
      browsing: browsing ?? this.browsing,
      marks: marks ?? this.marks,
      reviewed: reviewed ?? this.reviewed,
      mech: mech ?? this.mech,
      teams: teams ?? this.teams,
      duel: duel,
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
    'browsing': browsing,
    'drafts': {for (final entry in drafts.entries) entry.key: entry.value.toJson()},
    'reviewed': reviewed,
    'marks': [for (final mark in marks) mark.toJson()],
    'mech': mech.toJson(),
    'teams': teams?.toJson(),
    'duel': duel?.toJson(),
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
    if (game.active.isEmpty) return;
    var items = localSessionForSeed(game, seed);
    var level = 0;
    if (game.mechanic == 'duel') {
      level = await _duelLevel(gameId);
      items = dealDuel(game.active, level, seed);
    }
    if (maxItems != null && maxItems > 0 && items.length > maxItems) {
      items = items.sublist(0, maxItems);
    }
    state = _fresh(
      game: game,
      seed: seed,
      items: items,
      index: 0,
      sessionXp: 0,
      browsing: revealsAtReview(gameId),
      teams: isPartyGame(game) ? const LocalTeams.pending() : null,
      duel: game.mechanic == 'duel' ? DuelState(level: level, bot: botAnswers(items, level, seed)) : null,
    );
    await _persist();
  }

  /// Party games wait for the group to say how many teams play. A relay deals one chain per team.
  Future<void> setTeams(int count) async {
    final game = pack.tryGame(state.gameId);
    final teams = state.teams;
    if (game == null || teams == null || teams.ready || !partyTeamChoices.contains(count)) return;
    final items = game.mechanic == 'relay' ? dealRelay(game.active, count, state.seed) : state.items;
    state = _fresh(
      game: game,
      seed: state.seed,
      items: items,
      index: 0,
      sessionXp: 0,
      teams: LocalTeams(count: count, scores: List.filled(count, 0)),
    );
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

  WordGrid? _grid(LocalItem item) => item.raw['words'] is List ? gridOfItem(item, state.seed) : null;

  List<String> _found() => [for (final word in state.typed.split(',')) if (word.isNotEmpty) word];

  void _foundWord(LocalItem item, String word) {
    final targets = item.answer.split('|');
    if (!targets.contains(word)) {
      state = state.copyWith(path: const [], notice: 'That is not a word on the list.');
      return;
    }
    if (_found().contains(word)) {
      state = state.copyWith(path: const [], notice: '$word is already found.');
      return;
    }
    final got = {..._found(), word};
    state = state.copyWith(
      path: const [],
      typed: ([for (final target in targets) if (got.contains(target)) target]).join(','),
      clearNotice: true,
    );
  }

  /// A tap on a letter. The first tap marks where a word starts. The second marks where it ends.
  void tapCell(int row, int column) {
    final item = state.current;
    if (item == null || state.pending != null) return;
    if (state.path.isEmpty) {
      state = state.copyWith(path: ['$row,$column'], clearNotice: true);
      return;
    }
    final start = state.path.first.split(',');
    final fromRow = int.parse(start[0]);
    final fromColumn = int.parse(start[1]);
    if (fromRow == row && fromColumn == column) {
      state = state.copyWith(path: const [], clearNotice: true);
      return;
    }
    selectLine(fromRow, fromColumn, row, column);
  }

  /// A drag, or a start and end tap, from one letter to another.
  void selectLine(int fromRow, int fromColumn, int toRow, int toColumn) {
    final item = state.current;
    final grid = item == null ? null : _grid(item);
    if (item == null || grid == null || state.pending != null) return;
    final line = gridLine(fromRow, fromColumn, toRow, toColumn);
    if (line == null) {
      state = state.copyWith(path: const [], notice: 'Those letters are not in a straight line.');
      return;
    }
    final word = wordOnLine(grid, line, item.answer.split('|'));
    if (word == null) {
      state = state.copyWith(path: const [], notice: 'That is not a word on the list.');
      return;
    }
    _foundWord(item, word);
  }

  /// The word-list way to play: type a word seen in the rows of letters.
  void markWord(String typed) {
    final item = state.current;
    if (item == null || state.pending != null) return;
    final word = typed.toUpperCase().replaceAll(RegExp(r'[^A-Z]'), '');
    if (word.isEmpty) return;
    _foundWord(item, word);
  }

  /// Opens a hotspot, or says why it is locked.
  void inspect(String id) {
    final item = state.current;
    final scene = item == null ? null : sceneOf(item);
    final spot = scene?.spot(id);
    if (scene == null || spot == null || state.pending != null) return;
    if (!hotspotOpens(spot, state.mech.held)) {
      state = state.copyWith(notice: spot.lockedText.isEmpty ? 'It is locked.' : spot.lockedText);
      return;
    }
    final mech = state.mech;
    final gives = spot.gives;
    final held = gives == null || mech.held.contains(gives) ? mech.held : [...mech.held, gives];
    state = state.copyWith(
      mech: mech.copyWith(inspected: mech.inspected.contains(id) ? mech.inspected : [...mech.inspected, id], held: held),
      notice: gives == null || mech.held.contains(gives) ? null : 'You pick up ${scene.inventory[gives] ?? gives}.',
      clearNotice: gives == null || mech.held.contains(gives),
    );
  }

  /// Asks one menu question of a hidden answer or a witness, while questions remain.
  void askQuestion(String id) {
    final item = state.current;
    if (item == null || state.pending != null || state.mech.asked.contains(id)) return;
    final ask = askPlanOf(item);
    final interview = interviewPlanOf(item);
    final limit = ask?.limit ?? interview?.limit ?? 0;
    final known = ask?.question(id) != null || interview?.question(id) != null;
    if (!known) return;
    if (state.mech.asked.length >= limit) {
      state = state.copyWith(notice: 'No questions left. Make your choice.');
      return;
    }
    state = state.copyWith(mech: state.mech.copyWith(asked: [...state.mech.asked, id]), clearNotice: true);
  }

  void revealHint() {
    final item = state.current;
    if (item == null || state.pending != null) return;
    if (state.mech.hints >= hintsOf(item).length) return;
    state = state.copyWith(mech: state.mech.copyWith(hints: state.mech.hints + 1));
  }

  /// The turn timer ran out. The turn is skipped and scores nothing.
  Future<void> timeUp() async {
    if (state.pending != null || state.current == null) return;
    state = state.copyWith(selected: 'skip', revealed: true);
    await submit();
  }

  void revealPrompt() {
    if (state.pending != null) return;
    state = state.copyWith(revealed: true);
  }

  Future<void> submit() async {
    final game = pack.tryGame(state.gameId);
    final item = state.current;
    if (game == null || item == null || state.pending != null) return;
    final ready = switch (game.kind) {
      LocalKind.choose || LocalKind.act => state.selected != null,
      LocalKind.order => state.order.length == item.options.length,
      LocalKind.type => state.typed.trim().isNotEmpty,
      LocalKind.spell => state.spelled.isNotEmpty,
      LocalKind.grid => state.typed.trim().isNotEmpty,
    };
    if (!ready) {
      state = state.copyWith(notice: game.kind == LocalKind.grid ? 'Find at least one word first.' : 'Answer to continue.');
      return;
    }
    final scene = sceneOf(item);
    if (scene != null && !scene.unlocked(state.mech.inspected)) {
      final left = scene.remaining(state.mech.inspected);
      state = state.copyWith(notice: left == 1 ? 'Open one more clue first.' : 'Open $left more clues first.');
      return;
    }
    final correct = _matches(
      game,
      item,
      LocalDraft(selected: state.selected, order: state.order, typed: state.typed, spelled: state.spelled, path: state.path),
    );
    final decision = await store.awardXp(
      questionId: '${state.gameId}:${item.id}',
      xp: xpForLocal(correct: correct),
      seed: state.seed,
      mode: state.gameId,
    );
    await store.recordPlay(gameId: state.gameId, xp: decision.granted);
    await _recordMemory(item, correct);
    state = state.copyWith(
      clearNotice: true,
      pending: LocalOutcome(correct: correct, xpGranted: decision.granted, duplicate: decision.duplicate),
      sessionXp: state.sessionXp + decision.granted,
      teams: _scored(game, correct),
      marks: [
        for (final mark in state.marks)
          if (mark.itemId != item.id) mark,
        LocalMark(itemId: item.id, correct: correct, xpGranted: decision.granted, unanswered: false),
      ],
    );
    await _persist();
  }

  LocalTeams? _scored(LocalGame game, bool correct) {
    final teams = state.teams;
    if (teams == null || !teams.ready || !correct) return teams;
    return teams.scored(teamForTurn(game, state.index, teams.count));
  }

  bool _matches(LocalGame game, LocalItem item, LocalDraft draft) {
    if (game.kind == LocalKind.grid) {
      final found = draft.typed.split(',');
      return item.answer.split('|').every(found.contains);
    }
    return localAnswerMatches(
      game.kind,
      item,
      selected: draft.selected,
      order: draft.order,
      typed: draft.typed,
      spelled: draft.spelled.join(),
    );
  }

  void showQuestions() {
    state = state.copyWith(browsing: true, clearNotice: true);
  }

  void openQuestion(int index) {
    if (index < 0 || index >= state.items.length) return;
    final item = state.items[index];
    final draft = state.drafts[item.id];
    final letters = _shuffle(item.answer.split(''), state.seed + index);
    state = LocalState(
      phase: LocalPhase.playing,
      gameId: state.gameId,
      seed: state.seed,
      items: state.items,
      index: index,
      selected: draft?.selected,
      order: draft?.order ?? const [],
      typed: draft?.typed ?? '',
      letters: letters,
      spelled: draft?.spelled ?? const [],
      path: draft?.path ?? const [],
      revealed: false,
      notice: null,
      pending: null,
      sessionXp: state.sessionXp,
      lastCorrect: state.lastCorrect,
      drafts: state.drafts,
      browsing: false,
      marks: state.marks,
      reviewed: state.reviewed,
      teams: state.teams,
      duel: state.duel,
    );
  }

  Future<void> saveAnswer() async {
    final game = pack.tryGame(state.gameId);
    final item = state.current;
    if (game == null || item == null) return;
    if (game.mechanic == 'duel') {
      await submit();
      return;
    }
    final ready = switch (game.kind) {
      LocalKind.choose || LocalKind.act => state.selected != null,
      LocalKind.order => state.order.length == item.options.length,
      LocalKind.type => state.typed.trim().isNotEmpty,
      LocalKind.spell => state.spelled.isNotEmpty,
      LocalKind.grid => state.typed.trim().isNotEmpty,
    };
    if (!ready) {
      state = state.copyWith(notice: 'Answer this question before saving it.');
      return;
    }
    final drafts = Map<String, LocalDraft>.from(state.drafts);
    drafts[item.id] = LocalDraft(
      selected: state.selected,
      order: state.order,
      typed: state.typed,
      spelled: state.spelled,
      path: state.path,
    );
    state = state.copyWith(
      drafts: drafts,
      browsing: true,
      clearPending: true,
      notice: 'Saved. The answer stays hidden until you review.',
    );
    await _persist();
  }

  Future<void> _recordMemory(LocalItem item, bool correct) async {
    if (state.gameId != verseRepairGameId || item.evidence.isEmpty) return;
    await store.recordMemoryReview(verseId: item.evidence.first.verseId, rating: memoryRating(correct: correct));
  }

  Future<void> review() async {
    final game = pack.tryGame(state.gameId);
    if (game == null || game.mechanic == 'duel') return;
    final marks = <LocalMark>[];
    var xp = 0;
    for (final item in state.items) {
      final draft = state.drafts[item.id];
      if (draft == null) {
        marks.add(LocalMark(itemId: item.id, correct: false, xpGranted: 0, unanswered: true));
        continue;
      }
      final correct = _matches(game, item, draft);
      final decision = await store.awardXp(
        questionId: '${state.gameId}:${item.id}',
        xp: xpForLocal(correct: correct),
        seed: state.seed,
        mode: state.gameId,
      );
      await store.recordPlay(gameId: state.gameId, xp: decision.granted);
      await _recordMemory(item, correct);
      xp += decision.granted;
      marks.add(LocalMark(itemId: item.id, correct: correct, xpGranted: decision.granted, unanswered: false));
    }
    state = LocalState(
      phase: LocalPhase.playing,
      gameId: state.gameId,
      seed: state.seed,
      items: state.items,
      index: 0,
      selected: null,
      order: const [],
      typed: '',
      letters: const [],
      spelled: const [],
      path: const [],
      revealed: true,
      notice: null,
      pending: null,
      sessionXp: xp,
      drafts: state.drafts,
      browsing: false,
      marks: marks,
      reviewed: true,
      teams: state.teams,
      duel: state.duel,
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
        marks: state.marks,
        teams: state.teams,
        duel: state.duel,
      );
    } else {
      state = _fresh(
        game: game,
        seed: state.seed,
        items: state.items,
        index: next,
        sessionXp: state.sessionXp,
        phase: LocalPhase.playing,
        marks: state.marks,
        teams: state.teams,
        duel: state.duel,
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
    bool browsing = false,
    List<LocalMark> marks = const [],
    LocalTeams? teams,
    DuelState? duel,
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
      browsing: browsing,
      marks: marks,
      teams: teams,
      duel: duel,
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
    final rawDrafts = json['drafts'];
    final drafts = <String, LocalDraft>{};
    if (rawDrafts is Map) {
      for (final entry in rawDrafts.entries) {
        final value = entry.value;
        if (value is Map<String, Object?>) drafts['${entry.key}'] = LocalDraft.fromJson(value);
        if (value is Map) drafts['${entry.key}'] = LocalDraft.fromJson(Map<String, Object?>.from(value));
      }
    }
    final rawMech = json['mech'];
    final rawTeams = json['teams'];
    final rawDuel = json['duel'];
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
      drafts: drafts,
      browsing: json['browsing'] as bool? ?? false,
      reviewed: json['reviewed'] as bool? ?? false,
      marks: [
        for (final entry in json['marks'] as List<Object?>? ?? const [])
          if (entry is Map) LocalMark.fromJson(Map<String, Object?>.from(entry)),
      ],
      mech: rawMech is Map ? LocalMech.fromJson(Map<String, Object?>.from(rawMech)) : const LocalMech(),
      teams: rawTeams is Map ? LocalTeams.fromJson(Map<String, Object?>.from(rawTeams)) : null,
      duel: rawDuel is Map ? DuelState.fromJson(Map<String, Object?>.from(rawDuel)) : null,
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

  /// The level for the next duel: a win moves up one, a loss down one. The first duel is Medium.
  Future<int> _duelLevel(String id) async {
    final raw = await store.loadGameCheckpoint(id);
    if (raw == null) return 2;
    try {
      final saved = jsonDecode(raw);
      final rawDuel = saved is Map ? saved['duel'] : null;
      if (rawDuel is! Map) return 2;
      final duel = DuelState.fromJson(Map<String, Object?>.from(rawDuel));
      if (saved['phase'] != 'complete') return duel.level;
      final marks = [
        for (final entry in saved['marks'] as List<Object?>? ?? const [])
          if (entry is Map) LocalMark.fromJson(Map<String, Object?>.from(entry)),
      ];
      return nextDuelLevel(
        level: duel.level,
        player: marks.where((mark) => mark.correct).length,
        bot: duel.botScore(marks.length),
      );
    } catch (_) {
      return 2;
    }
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

  void selectLine(int fromRow, int fromColumn, int toRow, int toColumn) {
    _live.selectLine(fromRow, fromColumn, toRow, toColumn);
    state = _live.state;
  }

  void markWord(String typed) {
    _live.markWord(typed);
    state = _live.state;
  }

  void inspect(String id) {
    _live.inspect(id);
    state = _live.state;
  }

  void askQuestion(String id) {
    _live.askQuestion(id);
    state = _live.state;
  }

  void revealHint() {
    _live.revealHint();
    state = _live.state;
  }

  Future<void> setTeams(int count) async {
    await _live.setTeams(count);
    state = _live.state;
  }

  Future<void> timeUp() async {
    await _live.timeUp();
    state = _live.state;
    ref.invalidate(homeSnapshotProvider);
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

  void showQuestions() {
    _live.showQuestions();
    state = _live.state;
  }

  void openQuestion(int index) {
    _live.openQuestion(index);
    state = _live.state;
  }

  Future<void> saveAnswer() async {
    await _live.saveAnswer();
    state = _live.state;
  }

  Future<void> review() async {
    await _live.review();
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
