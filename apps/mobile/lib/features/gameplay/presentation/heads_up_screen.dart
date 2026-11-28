import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/settings.dart';
import '../../../design_system/bible_theme.dart';
import '../../../design_system/choice_tile.dart';
import '../../../design_system/feedback.dart';
import '../domain/heads_up.dart';
import '../domain/tilt.dart';

const _announceAt = {30, 10, 5};
const _tiltCooldown = Duration(milliseconds: 700);

Future<List<String>> _loadPacks() => Future.wait([
  rootBundle.loadString('assets/packs/who_am_i_v1.json'),
  rootBundle.loadString('assets/packs/who_said_it_v1.json'),
]);

enum _Stage { loading, setup, countdown, play, results }

class HeadsUpScreen extends ConsumerStatefulWidget {
  const HeadsUpScreen({super.key, this.packLoader});

  final Future<List<String>> Function()? packLoader;

  @override
  ConsumerState<HeadsUpScreen> createState() => _HeadsUpScreenState();
}

class _HeadsUpScreenState extends ConsumerState<HeadsUpScreen> {
  var _stage = _Stage.loading;
  var _level = HeadsUpLevel.mixed;
  var _deck = <HeadsUpCard>[];
  var _countdown = 3;
  var _hintsShown = 0;
  var _announcement = '';
  var _plays = 0;
  String? _error;
  HeadsUpRound? _round;
  Timer? _timer;
  Timer? _tiltTimer;
  StreamSubscription<double>? _tilt;
  final _detector = TiltDetector();
  var _tiltLocked = false;
  var _cue = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _tiltTimer?.cancel();
    _tilt?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final raw = await (widget.packLoader ?? _loadPacks)();
      final deck = buildHeadsUpDeck(raw);
      if (!mounted) return;
      setState(() {
        _deck = deck;
        _stage = _Stage.setup;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'The party cards could not be loaded.';
        _stage = _Stage.setup;
      });
    }
  }

  void _beginCountdown() {
    _timer?.cancel();
    setState(() {
      _countdown = 3;
      _stage = _Stage.countdown;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdown > 1) {
        setState(() => _countdown -= 1);
        return;
      }
      timer.cancel();
      _beginRound();
    });
  }

  void _beginRound() {
    _plays += 1;
    final seed = DateTime.now().microsecondsSinceEpoch + _plays;
    final round = HeadsUpRound(headsUpDeal(_deck, _level, seed))..start();
    setState(() {
      _round = round;
      _hintsShown = 0;
      _announcement = '';
      _stage = _Stage.play;
    });
    if (round.phase == HeadsUpPhase.finished) {
      _finish();
      return;
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    _listenForTilt();
  }

  bool get _tiltActive => _tilt != null;

  void _listenForTilt() {
    final source = ref.read(tiltSourceProvider);
    if (source == null || !ref.read(settingsProvider).tilt) return;
    _detector.reset();
    _tiltLocked = false;
    _cue = '';
    _tilt = source.listen(_onTilt, onError: (_) => setState(_stopTilt));
    setState(() {});
  }

  void _stopTilt() {
    _tiltTimer?.cancel();
    _tilt?.cancel();
    _tilt = null;
    _cue = '';
  }

  void _onTilt(double reading) {
    if (_stage != _Stage.play) return;
    final gesture = _detector.update(reading);
    if (gesture == null || _tiltLocked) return;
    _tiltLocked = true;
    _tiltTimer = Timer(_tiltCooldown, () {
      if (!mounted) return;
      setState(() {
        _tiltLocked = false;
        _cue = '';
      });
    });
    switch (gesture) {
      case TiltGesture.down:
        playFeedback(ref, correct: true);
        _cue = 'Correct';
        _answer((round) => round.correct());
      case TiltGesture.up:
        _cue = 'Passed';
        _answer((round) => round.pass());
    }
  }

  void _tick() {
    final round = _round!;
    round.tick(const Duration(seconds: 1));
    final seconds = round.remainingSeconds;
    setState(() {
      if (_announceAt.contains(seconds)) _announcement = '$seconds seconds left';
    });
    if (round.phase == HeadsUpPhase.finished) _finish();
  }

  void _answer(void Function(HeadsUpRound round) settle) {
    final round = _round!;
    if (round.current == null) return;
    settle(round);
    setState(() => _hintsShown = 0);
    if (round.phase == HeadsUpPhase.finished) _finish();
  }

  Future<void> _finish() async {
    _timer?.cancel();
    _stopTilt();
    final store = ref.read(progressStoreProvider);
    setState(() => _stage = _Stage.results);
    await store.recordPlay(gameId: headsUpGameId, xp: 0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Heads Up'),
        leading: IconButton(tooltip: 'Home', onPressed: () => context.go('/'), icon: const Icon(Icons.arrow_back)),
      ),
      body: SafeArea(
        child: switch (_stage) {
          _Stage.loading => const Padding(padding: EdgeInsets.all(20), child: Text('Loading cards…')),
          _Stage.setup => _setup(context),
          _Stage.countdown => _countdownView(context),
          _Stage.play => _play(context),
          _Stage.results => _results(context),
        },
      ),
    );
  }

  Widget _setup(BuildContext context) {
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Text(_error!, key: const Key('heads-up-error'), style: const TextStyle(fontSize: 16, height: 1.45)),
      );
    }
    final count = headsUpFilter(_deck, _level).length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        const Text(
          'Hold the phone to your forehead or pass it around. Everyone else gives hints until you guess the name. Correct scores a point. Pass moves on.',
          style: TextStyle(fontSize: 16, height: 1.45),
        ),
        const SizedBox(height: 16),
        Text('Difficulty', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final level in HeadsUpLevel.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ChoiceTile(
              key: Key('heads-up-level-${level.name}'),
              label: '${level.label} · ${headsUpFilter(_deck, level).length} cards',
              status: level == _level ? ChoiceStatus.selected : ChoiceStatus.idle,
              onTap: () => setState(() => _level = level),
            ),
          ),
        if (ref.watch(tiltSourceProvider) != null)
          SwitchListTile(
            key: const Key('heads-up-tilt'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Tilt to score'),
            subtitle: const Text('Tilt the phone down for correct and up to pass. The buttons still work.'),
            value: ref.watch(settingsProvider.select((settings) => settings.tilt)),
            onChanged: ref.read(settingsProvider.notifier).setTilt,
          ),
        const SizedBox(height: 8),
        FilledButton(
          key: const Key('heads-up-start'),
          onPressed: count == 0 ? null : _beginCountdown,
          child: Text('Start ${headsUpRoundDuration.inSeconds}-second round'),
        ),
      ],
    );
  }

  Widget _countdownView(BuildContext context) {
    return Center(
      child: Semantics(
        liveRegion: true,
        label: 'Get ready. $_countdown',
        excludeSemantics: true,
        child: AnimatedSwitcher(
          duration: motionDuration(context, ref, const Duration(milliseconds: 250)),
          child: Text(
            '$_countdown',
            key: ValueKey(_countdown),
            style: const TextStyle(fontSize: 160, fontWeight: FontWeight.w800, color: BibleColors.primary),
          ),
        ),
      ),
    );
  }

  Widget _play(BuildContext context) {
    final round = _round!;
    final card = round.current;
    if (card == null) return const SizedBox.shrink();
    final seconds = round.remainingSeconds;
    final canHint = _hintsShown < card.hints.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        children: [
          Row(
            children: [
              Semantics(
                liveRegion: true,
                label: _announcement,
                excludeSemantics: true,
                child: Text(
                  '${seconds}s',
                  key: const Key('heads-up-time'),
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: seconds <= 10 ? BibleColors.error : BibleColors.ink),
                ),
              ),
              const Spacer(),
              Semantics(
                label: 'Score ${round.score}',
                excludeSemantics: true,
                child: Text('Score ${round.score}', key: const Key('heads-up-score'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          if (_tiltActive)
            Semantics(
              liveRegion: true,
              label: _cue,
              excludeSemantics: true,
              child: AnimatedSwitcher(
                duration: motionDuration(context, ref, const Duration(milliseconds: 150)),
                child: Text(
                  _cue.isEmpty ? 'Tilt down for correct, up to pass' : _cue,
                  key: ValueKey(_cue),
                  style: const TextStyle(fontSize: 14, color: BibleColors.muted),
                ),
              ),
            ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      card.word,
                      key: const Key('heads-up-word'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 52, height: 1.15, fontWeight: FontWeight.w800, color: BibleColors.ink),
                    ),
                    for (var index = 0; index < _hintsShown; index++)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Text(
                          card.hints[index],
                          key: Key('heads-up-hint-$index'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 18, height: 1.4, color: BibleColors.muted),
                        ),
                      ),
                    if (canHint)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: TextButton(
                          key: const Key('heads-up-hint'),
                          onPressed: () => setState(() => _hintsShown += 1),
                          child: Text(_hintsShown == 0 ? 'Show a hint' : 'Show another hint'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('heads-up-pass'),
                  onPressed: () => _answer((round) => round.pass()),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(72)),
                  icon: const Icon(Icons.skip_next),
                  label: const Text('Pass'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  key: const Key('heads-up-correct'),
                  onPressed: () {
                    playFeedback(ref, correct: true);
                    _answer((round) => round.correct());
                  },
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(72)),
                  icon: const Icon(Icons.check),
                  label: const Text('Correct'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _results(BuildContext context) {
    final round = _round!;
    final results = round.results;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            'Score ${round.score}',
            key: const Key('heads-up-final-score'),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          results.isEmpty ? 'No cards were played.' : '${round.score} of ${results.length} cards guessed.',
          style: const TextStyle(fontSize: 16, height: 1.45),
        ),
        const SizedBox(height: 12),
        Column(
          key: const Key('heads-up-results'),
          children: [
            for (var index = 0; index < results.length; index++) _ResultRow(index: index, result: results[index]),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton(
          key: const Key('heads-up-again'),
          onPressed: () => setState(() => _stage = _Stage.setup),
          child: const Text('Play again'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const Key('heads-up-home'),
          onPressed: () => context.go('/'),
          child: const Text('Back home'),
        ),
      ],
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.index, required this.result});

  final int index;
  final HeadsUpResult result;

  @override
  Widget build(BuildContext context) {
    final (icon, color, label) = switch (result.outcome) {
      HeadsUpOutcome.correct => (Icons.check_circle, BibleColors.success, 'Correct'),
      HeadsUpOutcome.passed => (Icons.skip_next, BibleColors.muted, 'Passed'),
      HeadsUpOutcome.timeout => (Icons.timer_outlined, BibleColors.error, 'Time up'),
    };
    final reference = result.card.reference;
    return Card(
      child: ListTile(
        key: Key('heads-up-result-$index'),
        leading: Icon(icon, color: color),
        title: Text(result.card.word, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(reference.isEmpty ? label : '$label · $reference'),
      ),
    );
  }
}
