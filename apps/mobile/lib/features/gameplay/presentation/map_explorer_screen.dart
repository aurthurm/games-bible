import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../design_system/bible_theme.dart';
import '../../../design_system/celebration.dart';
import '../../../design_system/choice_tile.dart';
import '../../../design_system/feedback.dart';
import '../../../design_system/round_progress.dart';
import '../../../design_system/xp_count_up.dart';
import '../domain/map_explorer.dart';

const _mapAsset = 'assets/data/bible_places.json';
const _mapAspect = 1.5;
const _maxZoom = 8.0;
const _mapViewport = MapViewport();

class MapExplorerScreen extends ConsumerStatefulWidget {
  const MapExplorerScreen({super.key, this.datasetLoader, this.seed});

  final Future<String> Function()? datasetLoader;
  final int? seed;

  @override
  ConsumerState<MapExplorerScreen> createState() => _MapExplorerScreenState();
}

class _MapExplorerScreenState extends ConsumerState<MapExplorerScreen> {
  final _view = TransformationController();
  final _revealKey = GlobalKey();
  BiblePlaceDataset? _dataset;
  var _failed = false;
  late int _seed = widget.seed ?? DateTime.now().millisecondsSinceEpoch;
  var _round = <BiblePlace>[];
  var _results = <MapGuessResult>[];
  var _index = 0;
  var _listMode = false;
  var _finished = false;
  var _recorded = false;
  var _options = <MapRegion>[];
  GeoPoint? _guess;
  MapGuessResult? _result;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _view.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final source = await (widget.datasetLoader ?? () => rootBundle.loadString(_mapAsset))();
      final dataset = BiblePlaceDataset.fromJsonString(source);
      if (dataset.places.length < mapExplorerRoundSize) throw const FormatException('Not enough places');
      if (!mounted) return;
      setState(() {
        _dataset = dataset;
        _startRound();
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _startRound() {
    _round = selectMapRound(_dataset!.places, _seed);
    _results = [];
    _index = 0;
    _finished = false;
    _recorded = false;
    _enterPlace();
  }

  void _enterPlace() {
    _guess = null;
    _result = null;
    _view.value = Matrix4.identity();
    _options = _listMode ? regionOptions(_round[_index], _seed + _index) : [];
  }

  void _setMode(bool list) {
    setState(() {
      _listMode = list;
      _guess = null;
      _options = list ? regionOptions(_round[_index], _seed + _index) : [];
    });
  }

  void _place(GeoPoint point) {
    if (_result != null) return;
    setState(() => _guess = point);
  }

  void _lock() {
    final guess = _guess;
    if (guess == null || _result != null) return;
    _reveal(scoreMapGuess(_round[_index], guess));
  }

  void _pick(MapRegion region) {
    if (_result != null) return;
    _reveal(scoreRegionPick(_round[_index], region));
  }

  void _reveal(MapGuessResult result) {
    playFeedback(ref, correct: result.close);
    setState(() {
      _result = result;
      _guess = result.guess;
      _results = [..._results, result];
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _revealKey.currentContext;
      if (!mounted || target == null) return;
      Scrollable.ensureVisible(target, duration: motionDuration(context, ref), alignment: 0.1);
    });
  }

  void _next() {
    if (_index + 1 >= _round.length) {
      setState(() => _finished = true);
      _record();
      return;
    }
    setState(() {
      _index += 1;
      _enterPlace();
    });
  }

  Future<void> _record() async {
    if (_recorded) return;
    _recorded = true;
    final total = _results.fold<int>(0, (sum, result) => sum + result.points);
    await ref
        .read(progressStoreProvider)
        .recordPlay(
          gameId: mapExplorerGameId,
          xp: mapExplorerXp(total, rounds: _round.length),
        );
  }

  void _again() {
    setState(() {
      _seed += 1;
      _startRound();
    });
  }

  void _zoom(double factor, Size size) {
    final current = _view.value.getMaxScaleOnAxis();
    final target = (current * factor).clamp(1.0, _maxZoom);
    final change = target / current;
    final centre = Offset(size.width / 2, size.height / 2);
    final step = Matrix4(
      change,
      0,
      0,
      0, //
      0,
      change,
      0,
      0,
      0,
      0,
      1,
      0,
      centre.dx * (1 - change),
      centre.dy * (1 - change),
      0,
      1,
    );
    _view.value = step * _view.value;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Map Explorer'),
        leading: IconButton(tooltip: 'Back', onPressed: () => context.go('/'), icon: const Icon(Icons.arrow_back)),
      ),
      body: SafeArea(child: _body(context)),
    );
  }

  Widget _body(BuildContext context) {
    if (_failed) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('The places could not be loaded.', key: Key('map-error'), style: TextStyle(fontSize: 16)),
            const SizedBox(height: 12),
            FilledButton(key: const Key('map-retry'), onPressed: _load, child: const Text('Try again')),
          ],
        ),
      );
    }
    if (_dataset == null) {
      return const Padding(padding: EdgeInsets.all(20), child: Text('Loading places…'));
    }
    if (_finished) return _summary(context);
    final place = _round[_index];
    final result = _result;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RoundProgress(index: _index, total: _round.length),
          const SizedBox(height: 12),
          Semantics(
            header: true,
            child: Text(place.prompt, key: const Key('map-prompt'), style: Theme.of(context).textTheme.headlineSmall),
          ),
          const SizedBox(height: 4),
          Text('Clue: ${place.clue}', key: const Key('map-clue'), style: const TextStyle(fontSize: 16, height: 1.4)),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            key: const Key('map-mode'),
            showSelectedIcon: false,
            style: const ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(48, 48))),
            segments: const [
              ButtonSegment(value: false, icon: Icon(Icons.map_outlined), label: Text('Tap the map')),
              ButtonSegment(value: true, icon: Icon(Icons.list), label: Text('Use a list instead')),
            ],
            selected: {_listMode},
            onSelectionChanged: result == null ? (selection) => _setMode(selection.first) : null,
          ),
          const SizedBox(height: 12),
          if (_listMode && result == null) ..._listBody(place) else ..._mapBody(place),
          if (result != null) ...[
            const SizedBox(height: 12),
            _RevealCard(key: _revealKey, result: result),
            const SizedBox(height: 12),
            FilledButton(key: const Key('map-next'), onPressed: _next, child: Text(_index + 1 >= _round.length ? 'See results' : 'Next place')),
          ],
        ],
      ),
    );
  }

  List<Widget> _listBody(BiblePlace place) {
    return [
      Semantics(
        header: true,
        child: Text(
          'Which of these is closest to ${place.name}?',
          key: const Key('map-list-prompt'),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      const SizedBox(height: 4),
      const Text('Points depend on the distance from the middle of the region you pick.'),
      const SizedBox(height: 8),
      for (final region in _options)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: ChoiceTile(key: Key('map-option-${region.id}'), label: region.name, status: ChoiceStatus.idle, onTap: () => _pick(region)),
        ),
    ];
  }

  List<Widget> _mapBody(BiblePlace place) {
    final result = _result;
    final guess = _guess;
    final locked = result != null;
    return [
      LayoutBuilder(
        builder: (context, box) {
          final size = Size(box.maxWidth, box.maxWidth / _mapAspect);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                container: true,
                label:
                    'Map of the Mediterranean and Near East. '
                    '${locked ? 'The answer and your guess are marked.' : 'Tap to place a pin.'} Use a list instead if you prefer.',
                excludeSemantics: true,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: BibleColors.border),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: SizedBox(
                      width: size.width,
                      height: size.height,
                      child: InteractiveViewer(
                        transformationController: _view,
                        maxScale: _maxZoom,
                        child: ListenableBuilder(
                          listenable: _view,
                          builder: (context, _) => GestureDetector(
                            onTapUp: locked
                                ? null
                                : (details) {
                                    final point = _mapViewport.fit(size.width, size.height).unproject(details.localPosition.dx, details.localPosition.dy);
                                    _place(point);
                                  },
                            child: CustomPaint(
                              key: const Key('map-canvas'),
                              size: size,
                              painter: _MapPainter(
                                viewport: _mapViewport,
                                zoom: _view.value.getMaxScaleOnAxis(),
                                guess: guess,
                                guessLabel: _listMode ? 'Your pick' : 'Your guess',
                                truth: locked ? place.point : null,
                                truthLabel: place.name,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  IconButton(key: const Key('map-zoom-in'), tooltip: 'Zoom in', onPressed: () => _zoom(1.6, size), icon: const Icon(Icons.add)),
                  IconButton(key: const Key('map-zoom-out'), tooltip: 'Zoom out', onPressed: () => _zoom(1 / 1.6, size), icon: const Icon(Icons.remove)),
                  IconButton(key: const Key('map-zoom-reset'), tooltip: 'Reset map view', onPressed: () => _view.value = Matrix4.identity(), icon: const Icon(Icons.zoom_out_map)),
                  const Expanded(
                    child: Text(
                      'Pinch or drag to move the map.',
                      textAlign: TextAlign.end,
                      style: TextStyle(color: BibleColors.muted),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
      if (!locked) ...[
        Semantics(
          liveRegion: true,
          child: Text(guess == null ? 'Tap the map to drop your pin.' : 'Pin placed at $guess.', key: const Key('map-pin-status'), style: const TextStyle(fontSize: 16)),
        ),
        const SizedBox(height: 8),
        FilledButton(key: const Key('map-lock'), onPressed: guess == null ? null : _lock, child: const Text('Lock in guess')),
      ],
    ];
  }

  Widget _summary(BuildContext context) {
    final total = _results.fold<int>(0, (sum, result) => sum + result.points);
    final best = _round.length * mapExplorerMaxPoints;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SessionCelebration(
            title: 'Map round finished',
            xp: mapExplorerXp(total, rounds: _round.length),
          ),
          const SizedBox(height: 12),
          Semantics(
            header: true,
            child: Text('Total: $total of $best', key: const Key('map-summary-total'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
          ),
          const SizedBox(height: 12),
          for (final result in _results)
            Card(
              child: ListTile(
                key: Key('map-summary-${result.place.id}'),
                minVerticalPadding: 12,
                title: Text(result.place.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(['${formatKm(result.km)} away', if (result.pickedLabel != null) 'picked ${result.pickedLabel}', if (result.place.disputed) 'disputed site'].join(' · ')),
                trailing: Text('${result.points}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              ),
            ),
          const SizedBox(height: 12),
          FilledButton(key: const Key('map-again'), onPressed: _again, child: const Text('Play another round')),
          const SizedBox(height: 8),
          OutlinedButton(key: const Key('map-home'), onPressed: () => context.go('/'), child: const Text('Back home')),
          const SizedBox(height: 16),
          Text(
            _dataset!.attribution,
            key: const Key('map-attribution'),
            style: const TextStyle(fontSize: 13, color: BibleColors.muted),
          ),
        ],
      ),
    );
  }
}

class _RevealCard extends ConsumerWidget {
  const _RevealCard({super.key, required this.result});

  final MapGuessResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final place = result.place;
    final color = result.close ? BibleColors.success : BibleColors.error;
    final verdict = result.close ? 'Close' : 'Far off';
    final distance = '${formatKm(result.km)} away';
    final spoken = [
      '$verdict. ${result.pickedLabel == null ? '' : 'You picked ${result.pickedLabel}. '}$distance.',
      '${result.points} points.',
      'Reference ${place.passageLine}.',
      if (place.disputedWarning != null) place.disputedWarning!,
    ].join(' ');
    final warning = place.disputedWarning;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              liveRegion: true,
              container: true,
              label: spoken,
              excludeSemantics: true,
              child: Row(
                children: [
                  Icon(result.close ? Icons.check_circle : Icons.cancel, color: color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '$verdict: $distance',
                      key: const Key('map-result-distance'),
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: color),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(color: BibleColors.primarySoft, borderRadius: BorderRadius.circular(999)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      child: XpCountUp(
                        key: const Key('map-result-points'),
                        value: result.points,
                        format: (shown) => '+$shown points',
                        style: const TextStyle(fontWeight: FontWeight.w700, color: BibleColors.primary),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (result.pickedLabel != null) ...[const SizedBox(height: 8), Text('You picked ${result.pickedLabel}.', key: const Key('map-result-pick'))],
            const SizedBox(height: 8),
            Text('${place.name}: ${place.passageLine}', key: const Key('map-result-passages'), style: const TextStyle(fontSize: 16, height: 1.4)),
            const SizedBox(height: 4),
            Text(place.clue, style: const TextStyle(color: BibleColors.muted)),
            if (place.confidence > 0) ...[const SizedBox(height: 4), Text('Identification confidence: ${place.confidence} of 100', style: const TextStyle(color: BibleColors.muted))],
            if (warning != null) ...[
              const SizedBox(height: 8),
              DecoratedBox(
                key: const Key('map-disputed'),
                decoration: BoxDecoration(
                  color: BibleColors.surface,
                  border: Border.all(color: BibleColors.accent, width: 2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: BibleColors.ink, size: 22),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(warning, style: const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  const _MapPainter({required this.viewport, required this.zoom, required this.guess, required this.guessLabel, required this.truth, required this.truthLabel});

  final MapViewport viewport;
  final double zoom;
  final GeoPoint? guess;
  final String guessLabel;
  final GeoPoint? truth;
  final String truthLabel;

  @override
  void paint(Canvas canvas, Size size) {
    final projection = viewport.fit(size.width, size.height);
    final unit = 1 / zoom;
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()..color = BibleColors.background);

    final fill = Paint()..color = BibleColors.primarySoft;
    final land = Paint()..color = BibleColors.background;
    final coast = Paint()
      ..color = BibleColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2 * unit
      ..strokeJoin = StrokeJoin.round;
    final river = Paint()
      ..color = BibleColors.primary.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4 * unit
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final outline in mapOutlines) {
      final path = _path(outline, projection, close: outline.kind != OutlineKind.river);
      switch (outline.kind) {
        case OutlineKind.sea:
          canvas.drawPath(path, fill);
          canvas.drawPath(path, coast);
        case OutlineKind.island:
          canvas.drawPath(path, land);
          canvas.drawPath(path, coast);
        case OutlineKind.river:
          canvas.drawPath(path, river);
      }
    }

    _graticule(canvas, size, projection, unit);

    final guessPoint = guess;
    final truthPoint = truth;
    if (guessPoint != null && truthPoint != null) {
      final from = projection.project(guessPoint.lat, guessPoint.lon);
      final to = projection.project(truthPoint.lat, truthPoint.lon);
      _dashedLine(canvas, Offset(from.x, from.y), Offset(to.x, to.y), unit);
    }
    if (guessPoint != null) {
      final pixel = projection.project(guessPoint.lat, guessPoint.lon);
      _guessPin(canvas, Offset(pixel.x, pixel.y), unit);
      _label(canvas, guessLabel, Offset(pixel.x + 9 * unit, pixel.y + 4 * unit), unit, BibleColors.ink);
    }
    if (truthPoint != null) {
      final pixel = projection.project(truthPoint.lat, truthPoint.lon);
      _truthPin(canvas, Offset(pixel.x, pixel.y), unit);
      _label(canvas, truthLabel, Offset(pixel.x + 11 * unit, pixel.y - 16 * unit), unit, BibleColors.success);
    }
  }

  Path _path(MapOutline outline, MapProjection projection, {required bool close}) {
    final path = Path();
    for (var index = 0; index < outline.length; index++) {
      final point = outline.pointAt(index);
      final pixel = projection.project(point.lat, point.lon);
      if (index == 0) {
        path.moveTo(pixel.x, pixel.y);
      } else {
        path.lineTo(pixel.x, pixel.y);
      }
    }
    if (close) path.close();
    return path;
  }

  void _graticule(Canvas canvas, Size size, MapProjection projection, double unit) {
    final line = Paint()
      ..color = BibleColors.border
      ..strokeWidth = 0.8 * unit;
    final firstLat = (projection.minLat / 5).ceil() * 5;
    for (var lat = firstLat; lat <= projection.maxLat; lat += 5) {
      final y = projection.project(lat.toDouble(), projection.centerLon).y;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
      _label(canvas, '$lat°N', Offset(2 * unit, y - 12 * unit), unit, BibleColors.muted, size: 9);
    }
    final firstLon = (projection.minLon / 5).ceil() * 5;
    for (var lon = firstLon; lon <= projection.maxLon; lon += 5) {
      final x = projection.project(projection.centerLat, lon.toDouble()).x;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
      _label(canvas, '$lon°E', Offset(x + 2 * unit, size.height - 12 * unit), unit, BibleColors.muted, size: 9);
    }
  }

  void _dashedLine(Canvas canvas, Offset from, Offset to, double unit) {
    final paint = Paint()
      ..color = BibleColors.ink
      ..strokeWidth = 2 * unit;
    final length = (to - from).distance;
    if (length == 0) return;
    final direction = (to - from) / length;
    final dash = 7 * unit;
    for (var start = 0.0; start < length; start += dash * 2) {
      canvas.drawLine(from + direction * start, from + direction * min(start + dash, length), paint);
    }
  }

  void _guessPin(Canvas canvas, Offset centre, double unit) {
    canvas.drawCircle(centre, 8 * unit, Paint()..color = BibleColors.accent);
    canvas.drawCircle(
      centre,
      8 * unit,
      Paint()
        ..color = BibleColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * unit,
    );
    canvas.drawCircle(centre, 2.5 * unit, Paint()..color = BibleColors.ink);
  }

  void _truthPin(Canvas canvas, Offset centre, double unit) {
    final path = Path();
    for (var index = 0; index < 10; index++) {
      final radius = (index.isEven ? 11 : 4.8) * unit;
      final angle = -pi / 2 + index * pi / 5;
      final point = centre + Offset(cos(angle), sin(angle)) * radius;
      if (index == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = BibleColors.success);
    canvas.drawPath(
      path,
      Paint()
        ..color = BibleColors.surface
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 * unit,
    );
  }

  void _label(Canvas canvas, String text, Offset at, double unit, Color color, {double size = 12}) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontSize: size * unit, fontWeight: FontWeight.w700, color: color),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, at);
  }

  @override
  bool shouldRepaint(_MapPainter old) {
    return old.zoom != zoom || old.guess != guess || old.truth != truth || old.guessLabel != guessLabel || old.truthLabel != truthLabel;
  }
}
