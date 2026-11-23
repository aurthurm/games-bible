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
import '../gameplay/domain/local_round.dart';
import '../gameplay/domain/name_that_book.dart';
import '../gameplay/domain/who_said_it.dart';
import '../gameplay/domain/daily_five.dart';
import '../gameplay/domain/round_rhythm.dart';
import '../gameplay/domain/find_the_evidence.dart';
import '../gameplay/domain/finish_the_verse.dart';
import '../gameplay/domain/verse_scramble.dart';
import '../gameplay/domain/who_am_i.dart';
import 'play_suggestion.dart';

class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  var _exactMemory = false;
  var _busy = false;
  var _category = allGamesCategory;
  var _query = '';

  Future<void> _startWho({required bool resume}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final controller = ref.read(whoAmIControllerProvider.notifier);
    final restored = resume ? await controller.resume() : false;
    if (!resume || !restored) await controller.startNew();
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
    if (!resume || !restored) await controller.startNew();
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
    if (!resume || !restored) await controller.startNew();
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
      await controller.startNew(exactMemory: _exactMemory);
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
    return Scaffold(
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
            final dailyOpen = dailyRoundIsOpen(
              trailDate: trail?.date,
              completed: trail?.completed,
              today: today,
            );
            final open = _openIds(snapshot, dailyOpen);
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                const _OfflineLine(),
                const SizedBox(height: 10),
                Text(
                  'Bible Games',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Choose a game, or take the suggestion.',
                  style: TextStyle(fontSize: 15, height: 1.35, color: BibleColors.muted),
                ),
                const SizedBox(height: 14),
                _TrailCard(
                  step: trailStepName(trail),
                  busy: _busy,
                  open: dailyOpen,
                  onPlay: () {
                    if (!mounted) return;
                    context.go('/daily');
                  },
                ),
                const SizedBox(height: 10),
                _CaseCard(
                  open: open.contains('bible-detective'),
                  busy: _busy,
                  onPlay: () => _startLocal('bible-detective', resume: open.contains('bible-detective')),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Games',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: BibleColors.primary),
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const Key('game-search'),
                  decoration: const InputDecoration(hintText: 'Search games'),
                  onChanged: (value) => setState(() => _query = value),
                ),
                const SizedBox(height: 10),
                _CategoryBar(
                  selected: _category,
                  categories: categoriesOnOffer(gameListings),
                  onSelected: (id) => setState(() => _category = id),
                ),
                const SizedBox(height: 10),
                ..._listedGames(snapshot, open),
                const SizedBox(height: 8),
                Text(
                  '${pack.editionLabel}. Public release is off until the edition rights and a text check are cleared. ${pack.independentReview ? '' : 'This starter pack is local practice, not an independently reviewed question set.'}',
                  style: const TextStyle(fontSize: 13, height: 1.4, color: BibleColors.muted),
                ),
                TextButton(
                  key: const Key('progress-link'),
                  onPressed: () => context.push('/progress'),
                  child: Text(
                    snapshot.mastered == 0
                        ? 'Your progress'
                        : '${snapshot.mastered} verses practiced · ${snapshot.totalXp} XP',
                  ),
                ),
                TextButton(
                  key: const Key('about-link'),
                  onPressed: () => context.push('/about'),
                  child: const Text('What is turned off'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _listedGames(HomeSnapshot snapshot, Set<String> open) {
    final headings = _category == allGamesCategory
        ? {for (final heading in categoryHeadings(gameListings)) heading.id: heading.title}
        : const <String, String>{};
    final blocks = _category == allGamesCategory
        ? [for (final category in categoriesOnOffer(gameListings)) category.id]
        : [_category];
    final widgets = <Widget>[];
    for (final categoryId in blocks) {
      final query = _query.trim().toLowerCase();
      final games = [
        for (final game in gamesForCategory(gameListings, categoryId))
          if (query.isEmpty || '${game.title} ${game.summary}'.toLowerCase().contains(query)) game,
      ];
      if (games.isEmpty) continue;
      final title = headings[categoryId];
      if (title != null) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              title,
              key: Key('heading-$categoryId'),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: BibleColors.primary),
            ),
          ),
        );
      }
      for (final game in games) {
        widgets.add(
          _GameCard(
            game: game,
            open: open.contains(game.id),
            finished: _finished(game.id, snapshot),
            plays: snapshot.playCounts[game.id] ?? 0,
            busy: _busy,
            exactMemory: _exactMemory,
            onExactMemory: (value) => setState(() => _exactMemory = value),
            onPrimary: () => _primary(game.id, open.contains(game.id)),
            onSecondary: () => _secondary(game.id, open.contains(game.id), _finished(game.id, snapshot)),
          ),
        );
      }
    }
    return widgets;
  }

  Future<void> _primary(String id, bool open) {
    if (id == 'clue-creator') {
      context.go('/clues');
      return Future.value();
    }
    if (id == 'family-mixed') {
      context.go('/family');
      return Future.value();
    }
    if (id == 'challenge-a-friend' || id == 'live-quiz' || id == 'church-tournament') {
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
    if (localGameIds.contains(id)) return _startLocal(id, resume: !open && finished);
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
    if (snapshot.checkpoint != null && !snapshot.checkpoint!.completed) finishTheVerseGameId,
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
          const SizedBox(height: 4, child: ColoredBox(color: BibleColors.accent)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Today\'s trail',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: BibleColors.primary),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Daily Bible Five',
                  key: Key('suggestion-title'),
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, height: 1.2),
                ),
                const SizedBox(height: 4),
                Text(
                  step,
                  key: const Key('trail-step'),
                  style: const TextStyle(fontSize: 15, height: 1.35, color: BibleColors.muted),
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

class _CaseCard extends StatelessWidget {
  const _CaseCard({required this.open, required this.busy, required this.onPlay});

  final bool open;
  final bool busy;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Open case',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: BibleColors.primary),
            ),
            const SizedBox(height: 4),
            const Text('Bible Detective', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.2)),
            const SizedBox(height: 4),
            const Text(
              'One courtyard question. The verse is the case.',
              style: TextStyle(fontSize: 15, height: 1.35, color: BibleColors.muted),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                key: const Key('open-case'),
                onPressed: busy ? null : onPlay,
                child: Text(open ? 'Resume' : 'Open'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({
    required this.game,
    required this.open,
    required this.finished,
    required this.plays,
    required this.busy,
    required this.exactMemory,
    required this.onExactMemory,
    required this.onPrimary,
    required this.onSecondary,
  });

  final GameListing game;
  final bool open;
  final bool finished;
  final int plays;
  final bool busy;
  final bool exactMemory;
  final ValueChanged<bool> onExactMemory;
  final VoidCallback onPrimary;
  final VoidCallback onSecondary;

  @override
  Widget build(BuildContext context) {
    final status = open ? 'Open round' : (plays == 0 ? '' : (plays == 1 ? '1 play' : '$plays plays'));
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(game.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.2)),
              if (status.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  status,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: BibleColors.primary),
                ),
              ],
              const SizedBox(height: 4),
              Text(
                game.summary,
                style: const TextStyle(fontSize: 14, height: 1.35, color: BibleColors.muted),
              ),
              const SizedBox(height: 10),
              SizedBox(width: double.infinity, child: _primaryButton()),
              ..._secondary(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _primaryButton() {
    final action = _primaryAction();
    return OutlinedButton(
      key: action.key,
      onPressed: busy ? null : onPrimary,
      child: Text(action.label),
    );
  }

  _Action _primaryAction() {
    switch (game.id) {
      case dailyFiveGameId:
        return _Action(const Key('daily-five'), open ? 'Continue' : 'Open');
      case finishTheVerseGameId:
        if (open) return const _Action(Key('resume'), 'Resume this round');
        return _Action(const Key('play-now'), finished ? 'Play again' : 'Play now');
      case whoAmIGameId:
        if (open) return const _Action(Key('who-resume'), 'Resume');
        return const _Action(Key('who-am-i'), 'Play');
      case verseScrambleGameId:
        if (open) return const _Action(Key('scramble-resume'), 'Resume');
        return const _Action(Key('verse-scramble'), 'Play');
      case findTheEvidenceGameId:
        if (open) return const _Action(Key('evidence-resume'), 'Resume');
        return const _Action(Key('find-the-evidence'), 'Play');
      case connectionsGameId:
        if (open) return const _Action(Key('connections-resume'), 'Resume');
        return const _Action(Key('connections'), 'Play');
      case chapterGameId:
        if (open) return const _Action(Key('chapter-resume'), 'Resume');
        return const _Action(Key('chapter'), 'Play');
      case whoSaidItGameId:
        if (open) return const _Action(Key('who-said-resume'), 'Resume');
        return const _Action(Key('who-said-it'), 'Play');
      case nameThatBookGameId:
        if (open) return const _Action(Key('book-resume'), 'Resume');
        return const _Action(Key('name-that-book'), 'Play');
      default:
        if (localGameIds.contains(game.id)) {
          return open ? _Action(Key('${game.id}-resume'), 'Resume') : _Action(Key(game.id), 'Play');
        }
        return const _Action(Key('unknown-game'), 'Play');
    }
  }

  List<Widget> _secondary() {
    if (game.id == finishTheVerseGameId) {
      return [
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                exactMemory ? 'Exact memory is on.' : 'Exact memory is off.',
                style: const TextStyle(fontSize: 13, height: 1.3, color: BibleColors.muted),
              ),
            ),
            Switch(
              key: const Key('exact-memory'),
              value: exactMemory,
              onChanged: busy ? null : onExactMemory,
            ),
          ],
        ),
        Text(
          exactMemory
              ? 'Capitals and punctuation count. The play screen shows the full rule.'
              : 'Practice ignores capitals and punctuation.',
          style: const TextStyle(fontSize: 13, height: 1.35, color: BibleColors.muted),
        ),
        if (open)
          TextButton(
            key: const Key('start-over'),
            onPressed: busy ? null : onSecondary,
            child: const Text('Start over'),
          )
        else if (finished)
          TextButton(
            key: const Key('round-summary'),
            onPressed: busy ? null : onSecondary,
            child: const Text('Round summary'),
          ),
      ];
    }
    if (open && game.id != dailyFiveGameId) {
      return [
        TextButton(
          key: _restartKey(game.id),
          onPressed: busy ? null : onSecondary,
          child: const Text('Start over'),
        ),
      ];
    }
    if (finished) {
      return [
        TextButton(
          key: _summaryKey(game.id),
          onPressed: busy ? null : onSecondary,
          child: const Text('Summary'),
        ),
      ];
    }
    return const [];
  }
}

class _Action {
  const _Action(this.key, this.label);

  final Key key;
  final String label;
}

Key _restartKey(String id) {
  if (localGameIds.contains(id)) return Key(id);
  switch (id) {
    case whoAmIGameId:
      return const Key('who-am-i');
    case verseScrambleGameId:
      return const Key('verse-scramble');
    case findTheEvidenceGameId:
      return const Key('find-the-evidence');
    case connectionsGameId:
      return const Key('connections');
    case chapterGameId:
      return const Key('chapter');
    case whoSaidItGameId:
      return const Key('who-said-it');
    case nameThatBookGameId:
      return const Key('name-that-book');
    default:
      return const Key('start-over');
  }
}

Key _summaryKey(String id) {
  switch (id) {
    case whoAmIGameId:
      return const Key('who-summary');
    case verseScrambleGameId:
      return const Key('scramble-summary');
    case findTheEvidenceGameId:
      return const Key('evidence-summary');
    case connectionsGameId:
      return const Key('connections-summary');
    case chapterGameId:
      return const Key('chapter-summary');
    case whoSaidItGameId:
      return const Key('who-said-summary');
    case nameThatBookGameId:
      return const Key('book-summary');
    default:
      return const Key('round-summary');
  }
}

class _CategoryBar extends StatelessWidget {
  const _CategoryBar({
    required this.selected,
    required this.categories,
    required this.onSelected,
  });

  final String selected;
  final List<GameCategory> categories;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final chips = <Widget>[
      _chip(allGamesCategory, 'All'),
      for (final category in categories) _chip(category.id, category.title),
    ];
    return SingleChildScrollView(
      key: const Key('category-bar'),
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var index = 0; index < chips.length; index++) ...[
            if (index > 0) const SizedBox(width: 8),
            chips[index],
          ],
        ],
      ),
    );
  }

  Widget _chip(String id, String label) {
    final chosen = id == selected;
    return ChoiceChip(
      key: Key('category-$id'),
      label: Text(label),
      selected: chosen,
      showCheckmark: false,
      onSelected: (_) => onSelected(id),
      selectedColor: BibleColors.primary,
      backgroundColor: BibleColors.surface,
      labelStyle: TextStyle(
        color: chosen ? BibleColors.surface : BibleColors.ink,
        fontWeight: FontWeight.w700,
        fontSize: 14,
      ),
      side: BorderSide(color: chosen ? BibleColors.primary : BibleColors.border),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
  }
}

class _OfflineLine extends StatelessWidget {
  const _OfflineLine();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Icon(Icons.offline_pin, color: BibleColors.primary, size: 18),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            'On this device',
            style: TextStyle(color: BibleColors.primary, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
