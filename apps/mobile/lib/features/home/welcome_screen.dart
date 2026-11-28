import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import 'household.dart';
import '../../design_system/bible_theme.dart';
import '../gameplay/application/chapter_session.dart';
import '../gameplay/application/connections_session.dart';
import '../gameplay/application/local_round_session.dart';
import '../gameplay/application/name_that_book_session.dart';
import '../gameplay/application/who_said_it_session.dart';
import '../gameplay/application/daily_five_session.dart';
import '../gameplay/application/find_the_evidence_session.dart';
import '../gameplay/application/play_session.dart';
import '../gameplay/application/verse_scramble_session.dart';
import '../gameplay/application/who_am_i_session.dart';
import '../gameplay/domain/chapter_challenge.dart';
import '../gameplay/domain/connections.dart';
import '../gameplay/domain/heads_up.dart';
import '../gameplay/domain/local_round.dart';
import '../gameplay/domain/map_explorer.dart';
import '../gameplay/domain/name_that_book.dart';
import '../gameplay/domain/who_said_it.dart';
import '../gameplay/domain/daily_five.dart';
import '../gameplay/domain/round_rhythm.dart';
import '../gameplay/domain/find_the_evidence.dart';
import '../gameplay/domain/finish_the_verse.dart';
import '../gameplay/domain/verse_scramble.dart';
import '../gameplay/domain/who_am_i.dart';
import 'book_choice.dart';
import 'book_chooser.dart';
import 'game_shelves.dart';
import 'play_suggestion.dart';
import 'review_queue.dart';
import '../progress/progress_store.dart';

class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  var _exactMemory = false;
  var _busy = false;
  var _query = '';
  final _search = TextEditingController();
  final _shelves = GlobalKey();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _startWho({required bool resume}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final controller = ref.read(whoAmIControllerProvider.notifier);
    final restored = resume ? await controller.resume() : false;
    if (!resume || !restored) {
      final pack = ref.read(whoPackProvider);
      final chosen = await _askBook(
        pack.items.where((item) => !item.withdrawn).map((item) => item.book),
      );
      if (!mounted || chosen == null) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      await controller.startNew(book: _engineBook(chosen));
    }
    if (!mounted) return;
    final phase = ref.read(whoAmIControllerProvider).phase;
    setState(() => _busy = false);
    if (!mounted) return;
    if (phase == WhoPhase.complete) {
      context.go('/who/results');
    } else {
      context.go('/who');
    }
  }

  Future<void> _startScramble({required bool resume}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final controller = ref.read(verseScrambleControllerProvider.notifier);
    final restored = resume ? await controller.resume() : false;
    if (!resume || !restored) {
      final pack = ref.read(scramblePackProvider);
      final chosen = await _askBook(
        pack.items.where((item) => !item.withdrawn).map((item) => item.book),
      );
      if (!mounted || chosen == null) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      await controller.startNew(book: _engineBook(chosen));
    }
    if (!mounted) return;
    final phase = ref.read(verseScrambleControllerProvider).phase;
    setState(() => _busy = false);
    if (!mounted) return;
    if (phase == ScramblePhase.complete) {
      context.go('/scramble/results');
    } else {
      context.go('/scramble');
    }
  }

  Future<void> _startEvidence({required bool resume}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final controller = ref.read(findTheEvidenceControllerProvider.notifier);
    final restored = resume ? await controller.resume() : false;
    if (!resume || !restored) {
      final pack = ref.read(evidencePackProvider);
      final chosen = await _askBook(
        pack.items.where((item) => !item.withdrawn).map((item) => item.book),
      );
      if (!mounted || chosen == null) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      await controller.startNew(book: _engineBook(chosen));
    }
    if (!mounted) return;
    final phase = ref.read(findTheEvidenceControllerProvider).phase;
    setState(() => _busy = false);
    if (!mounted) return;
    if (phase == EvidencePhase.complete) {
      context.go('/evidence/results');
    } else {
      context.go('/evidence');
    }
  }

  Future<String?> _askBook(Iterable<String?> books) {
    return showBookChooser(context, booksOnOffer(books));
  }

  String? _engineBook(String chosen) => chosen.isEmpty ? null : chosen;

  Future<void> _startReview(List<QueuedReview> queue) async {
    if (_busy) return;
    setState(() => _busy = true);
    final order = <String>[];
    for (final item in queue) {
      if (!order.contains(item.gameId)) order.add(item.gameId);
    }
    for (final gameId in order) {
      final ids = [
        for (final item in queue)
          if (item.gameId == gameId) item.questionId,
      ];
      final route = await _openReview(gameId, ids);
      if (route == null) continue;
      if (!mounted) return;
      setState(() => _busy = false);
      if (!mounted) return;
      context.go(route);
      return;
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<String?> _openReview(String gameId, List<String> ids) async {
    switch (gameId) {
      case finishTheVerseGameId:
        final started = await ref
            .read(playControllerProvider.notifier)
            .startReview(ids);
        return started ? '/play' : null;
      case whoAmIGameId:
        final started = await ref
            .read(whoAmIControllerProvider.notifier)
            .startReview(ids);
        return started ? '/who' : null;
      case verseScrambleGameId:
        final started = await ref
            .read(verseScrambleControllerProvider.notifier)
            .startReview(ids);
        return started ? '/scramble' : null;
      case findTheEvidenceGameId:
        final started = await ref
            .read(findTheEvidenceControllerProvider.notifier)
            .startReview(ids);
        return started ? '/evidence' : null;
      default:
        return null;
    }
  }

  Future<void> _startConnections({required bool resume}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final controller = ref.read(connectionsControllerProvider.notifier);
    final restored = resume ? await controller.resume() : false;
    if (!resume || !restored) await controller.startNew();
    if (!mounted) return;
    setState(() => _busy = false);
    if (!mounted) return;
    context.go('/connections');
  }

  Future<void> _startChapter({required bool resume}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final controller = ref.read(chapterControllerProvider.notifier);
    final restored = resume ? await controller.resume() : false;
    if (!resume || !restored) await controller.startNew();
    if (!mounted) return;
    setState(() => _busy = false);
    if (!mounted) return;
    context.go('/chapter');
  }

  Future<void> _startWhoSaid({required bool resume}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final controller = ref.read(whoSaidControllerProvider.notifier);
    final restored = resume ? await controller.resume() : false;
    if (!resume || !restored) await controller.startNew();
    if (!mounted) return;
    setState(() => _busy = false);
    if (!mounted) return;
    context.go('/who-said-it');
  }

  Future<void> _startBook({required bool resume}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final controller = ref.read(nameThatBookControllerProvider.notifier);
    final restored = resume ? await controller.resume() : false;
    if (!resume || !restored) await controller.startNew();
    if (!mounted) return;
    setState(() => _busy = false);
    if (!mounted) return;
    context.go('/name-that-book');
  }

  Future<void> _start({required bool resume}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final controller = ref.read(playControllerProvider.notifier);
    final restored = resume ? await controller.resume() : false;
    if (!resume || !restored) {
      final pack = ref.read(packProvider);
      final chosen = await _askBook(
        pack.items.where((item) => !item.withdrawn).map((item) => item.book),
      );
      if (!mounted || chosen == null) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      await controller.startNew(
        exactMemory: _exactMemory,
        book: _engineBook(chosen),
      );
    }
    if (!mounted) return;
    final phase = ref.read(playControllerProvider).phase;
    setState(() => _busy = false);
    if (!mounted) return;
    if (phase == PlayPhase.complete) {
      context.go('/results');
    } else {
      context.go('/play');
    }
  }

  Future<void> _startLocal(String id, {required bool resume}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final controller = ref.read(localRoundControllerProvider.notifier);
    final restored = resume ? await controller.resume(id) : false;
    if (!resume || !restored) {
      final level = await householdLevel(ref.read(progressStoreProvider));
      await controller.start(id, maxItems: level == 'short' ? 1 : null);
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (!mounted) return;
    context.go('/round');
  }

  @override
  Widget build(BuildContext context) {
    final home = ref.watch(homeSnapshotProvider);
    final pack = ref.watch(packProvider);
    final today = ref.watch(dailyDateProvider);
    final hidden = ref.watch(hiddenGamesProvider);
    return PopScope(
      canPop: _query.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _query.isEmpty) return;
        _search.clear();
        setState(() => _query = '');
      },
      child: Scaffold(
      body: SafeArea(
        child: home.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(20),
            child: Text('Loading practice…'),
          ),
          error: (error, stack) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Progress could not be read on this device.'),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => ref.invalidate(homeSnapshotProvider),
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
          data: (snapshot) {
            final trail = _trail(snapshot.dailyCheckpoint);
            final todayTrail = trail?.date == today ? trail : null;
            final dailyOpen = dailyRoundIsOpen(
              trailDate: trail?.date,
              completed: trail?.completed,
              today: today,
            );
            final open = _openIds(snapshot, dailyOpen);
            final next = suggestNextPlay(
              playCounts: snapshot.playCounts,
              lastPlayedAt: snapshot.lastPlayedAt,
              inProgress: open,
              dailyDoneToday: dailyIsDoneToday(
                trailDate: trail?.date,
                completed: trail?.completed,
                today: today,
              ),
              queued: snapshot.reviewQueue,
              hidden: hidden,
            );
            return ListView(
              key: const Key('home-list'),
              padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + MediaQuery.viewInsetsOf(context).bottom),
              children: [
                _OfflineLine(streak: snapshot.streak),
                const SizedBox(height: 10),
                Text(
                  'Bible Games',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700, height: 1.15),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Choose a game, or take the suggestion.',
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.35,
                    color: BibleColors.muted,
                  ),
                ),
                const SizedBox(height: 14),
                if (_query.trim().isEmpty)
                  if (next.gameId == reviewPlayId)
                    _ReviewCard(
                      reason: next.reason,
                      busy: _busy,
                      onReview: () => _startReview(snapshot.reviewQueue),
                    )
                  else if (next.gameId == dailyFiveGameId)
                    _TrailCard(
                      step: trailStepName(todayTrail),
                      busy: _busy,
                      open: dailyOpen,
                      onPlay: () {
                        if (!mounted) return;
                        context.go('/daily');
                      },
                    )
                  else
                    _NextCard(
                      title: next.title,
                      reason: next.reason,
                      resume: next.resume,
                      busy: _busy,
                      onPlay: () => _primary(next.gameId, next.resume),
                    ),
                if (_query.trim().isEmpty && next.gameId != dailyFiveGameId)
                  TextButton(
                    key: const Key('daily-link'),
                    onPressed: () => context.go('/daily'),
                    child: Text('Daily Bible Five · ${trailStepName(todayTrail)}'),
                  ),
                if (_query.trim().isEmpty) const SizedBox(height: 18),
                const Text(
                  'Games',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: BibleColors.primary,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const Key('game-search'),
                  controller: _search,
                  decoration: const InputDecoration(hintText: 'Search games'),
                  textInputAction: TextInputAction.search,
                  onChanged: (value) {
                    setState(() => _query = value);
                    if (value.trim().isEmpty) return;
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      final target = _shelves.currentContext;
                      if (target == null) return;
                      Scrollable.ensureVisible(target, alignment: 0.02, duration: const Duration(milliseconds: 180));
                    });
                  },
                ),
                const SizedBox(height: 14),
                GameShelves(
                  key: _shelves,
                  games: [
                    for (final game in gameListings)
                      if (!hidden.contains(game.id))
                        ShelfGame(
                          game: game,
                          open: open.contains(game.id),
                          finished: _finished(game.id, snapshot),
                          plays: snapshot.playCounts[game.id] ?? 0,
                          questions: ref.watch(questionCountsProvider)[game.id],
                        ),
                  ],
                  query: _query,
                  busy: _busy,
                  exactMemory: _exactMemory,
                  onExactMemory: (value) =>
                      setState(() => _exactMemory = value),
                  onPrimary: (tile) => _primary(tile.game.id, tile.open),
                  onSecondary: (tile) =>
                      _secondary(tile.game.id, tile.open, tile.finished),
                ),
                const SizedBox(height: 8),
                Text(
                  '${pack.editionLabel}.',
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: BibleColors.muted,
                  ),
                ),
                Wrap(
                  children: [
                    TextButton(
                      key: const Key('progress-link'),
                      onPressed: () => context.push('/progress'),
                      child: Text(
                        snapshot.cleanRecalls == 0 && snapshot.totalXp == 0
                            ? 'Your progress'
                            : '${snapshot.cleanRecalls} recalled cleanly · ${snapshot.totalXp} XP',
                      ),
                    ),
                    TextButton(
                      key: const Key('settings-link'),
                      onPressed: () => context.push('/settings'),
                      child: const Text('Settings'),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    ),
    );
  }

  Future<void> _primary(String id, bool open) {
    if (id == 'memory-ladder') {
      context.go('/memory');
      return Future.value();
    }
    if (id == 'daily-reference') {
      context.go('/daily-reference');
      return Future.value();
    }
    if (id == 'section-guess') {
      context.go('/section-guess');
      return Future.value();
    }
    if (id == 'pair-match') {
      context.go('/pair-match');
      return Future.value();
    }
    if (id == mapExplorerGameId) {
      context.go('/map-explorer');
      return Future.value();
    }
    if (id == headsUpGameId) {
      context.go('/heads-up');
      return Future.value();
    }
    if (id == 'clue-creator') {
      context.go('/clues');
      return Future.value();
    }
    if (id == 'family-mixed') {
      context.go('/family');
      return Future.value();
    }
    if (id == 'challenge-a-friend' ||
        id == 'live-quiz' ||
        id == 'church-tournament') {
      context.go('/together?mode=$id');
      return Future.value();
    }
    if (localGameIds.contains(id)) return _startLocal(id, resume: open);
    switch (id) {
      case dailyFiveGameId:
        context.go('/daily');
        return Future.value();
      case finishTheVerseGameId:
        return _start(resume: open);
      case whoAmIGameId:
        return _startWho(resume: open);
      case verseScrambleGameId:
        return _startScramble(resume: open);
      case findTheEvidenceGameId:
        return _startEvidence(resume: open);
      case connectionsGameId:
        return _startConnections(resume: open);
      case chapterGameId:
        return _startChapter(resume: open);
      case whoSaidItGameId:
        return _startWhoSaid(resume: open);
      case nameThatBookGameId:
        return _startBook(resume: open);
      default:
        return Future.value();
    }
  }

  Future<void> _secondary(String id, bool open, bool finished) {
    if (localGameIds.contains(id)) {
      return _startLocal(id, resume: !open && finished);
    }
    switch (id) {
      case finishTheVerseGameId:
        return _start(resume: !open && finished);
      case whoAmIGameId:
        return _startWho(resume: !open && finished);
      case verseScrambleGameId:
        return _startScramble(resume: !open && finished);
      case findTheEvidenceGameId:
        return _startEvidence(resume: !open && finished);
      case connectionsGameId:
        return _startConnections(resume: !open && finished);
      case chapterGameId:
        return _startChapter(resume: !open && finished);
      case whoSaidItGameId:
        return _startWhoSaid(resume: !open && finished);
      case nameThatBookGameId:
        return _startBook(resume: !open && finished);
      default:
        return Future.value();
    }
  }
}

DailyTrail? _trail(String? raw) {
  if (raw == null) return null;
  try {
    return DailyTrail.decode(raw);
  } catch (_) {
    return null;
  }
}

Set<String> _openIds(HomeSnapshot snapshot, bool dailyOpen) {
  return {
    if (snapshot.checkpoint != null && !snapshot.checkpoint!.completed)
      finishTheVerseGameId,
    if (snapshot.whoHome == WhoHome.playing) whoAmIGameId,
    if (snapshot.scrambleHome == ScrambleHome.playing) verseScrambleGameId,
    if (snapshot.evidenceHome == EvidenceHome.playing) findTheEvidenceGameId,
    if (snapshot.connectionsHome == ConnectionsHome.playing) connectionsGameId,
    if (snapshot.chapterHome == ChapterHome.playing) chapterGameId,
    if (snapshot.whoSaidHome == WhoSaidHome.playing) whoSaidItGameId,
    if (snapshot.bookHome == BookHome.playing) nameThatBookGameId,
    for (final id in localGameIds)
      if (snapshot.localHomes[id] == 'playing') id,
    if (dailyOpen) dailyFiveGameId,
  };
}

bool _finished(String id, HomeSnapshot snapshot) {
  switch (id) {
    case finishTheVerseGameId:
      final checkpoint = snapshot.checkpoint;
      return checkpoint != null && checkpoint.completed;
    case whoAmIGameId:
      return snapshot.whoHome == WhoHome.complete;
    case verseScrambleGameId:
      return snapshot.scrambleHome == ScrambleHome.complete;
    case findTheEvidenceGameId:
      return snapshot.evidenceHome == EvidenceHome.complete;
    case connectionsGameId:
      return snapshot.connectionsHome == ConnectionsHome.complete;
    case chapterGameId:
      return snapshot.chapterHome == ChapterHome.complete;
    case whoSaidItGameId:
      return snapshot.whoSaidHome == WhoSaidHome.complete;
    case nameThatBookGameId:
      return snapshot.bookHome == BookHome.complete;
    default:
      return snapshot.localHomes[id] == 'complete';
  }
}

class _TrailCard extends StatelessWidget {
  const _TrailCard({
    required this.step,
    required this.busy,
    required this.open,
    required this.onPlay,
  });

  final String step;
  final bool busy;
  final bool open;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(
            height: 4,
            child: ColoredBox(color: BibleColors.accent),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Today\'s trail',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: BibleColors.primary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Daily Bible Five',
                  key: Key('suggestion-title'),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  step,
                  key: const Key('trail-step'),
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.35,
                    color: BibleColors.muted,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('suggestion-play'),
                    onPressed: busy ? null : onPlay,
                    child: Text(open ? 'Continue' : 'Open'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NextCard extends StatelessWidget {
  const _NextCard({
    required this.title,
    required this.reason,
    required this.resume,
    required this.busy,
    required this.onPlay,
  });

  final String title;
  final String reason;
  final bool resume;
  final bool busy;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(
            height: 4,
            child: ColoredBox(color: BibleColors.accent),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  resume ? 'Pick up where you left off' : 'Suggested next',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: BibleColors.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  key: const Key('suggestion-title'),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  reason,
                  key: const Key('trail-step'),
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.35,
                    color: BibleColors.muted,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('suggestion-play'),
                    onPressed: busy ? null : onPlay,
                    child: Text(resume ? 'Continue' : 'Play'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.reason,
    required this.busy,
    required this.onReview,
  });

  final String reason;
  final bool busy;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(
            height: 4,
            child: ColoredBox(color: BibleColors.accent),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Waiting',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: BibleColors.primary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Review',
                  key: Key('suggestion-title'),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  reason,
                  key: const Key('trail-step'),
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.35,
                    color: BibleColors.muted,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('suggestion-play'),
                    onPressed: busy ? null : onReview,
                    child: const Text('Review'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflineLine extends StatelessWidget {
  const _OfflineLine({required this.streak});

  final StreakSummary streak;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.offline_pin, color: BibleColors.primary, size: 18),
            SizedBox(width: 8),
            Flexible(
              child: Text(
                'On this device',
                style: TextStyle(
                  color: BibleColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        if (streak.current > 0)
          Semantics(
            label: '${streak.current} day streak${streak.playedToday ? '' : '. Play today to keep it'}',
            excludeSemantics: true,
            child: Row(
              key: const Key('home-streak'),
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.local_fire_department, color: streak.playedToday ? BibleColors.accent : BibleColors.muted, size: 20),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    '${streak.current}-day streak',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
