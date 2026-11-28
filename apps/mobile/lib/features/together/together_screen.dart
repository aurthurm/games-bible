import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../design_system/bible_theme.dart';
import '../../design_system/choice_tile.dart';
import '../home/household.dart';
import 'league_section.dart';
import 'live_round.dart';
import 'room_api.dart';

const _slugMetaKey = 'league_slug';
const _pollEvery = Duration(seconds: 2);
const _tickEvery = Duration(milliseconds: 250);

class TogetherScreen extends ConsumerStatefulWidget {
  const TogetherScreen({super.key, required this.mode});

  final String mode;

  @override
  ConsumerState<TogetherScreen> createState() => _TogetherScreenState();
}

class _TogetherScreenState extends ConsumerState<TogetherScreen> {
  final _urlField = TextEditingController();
  final _slugField = TextEditingController(text: 'global');
  String _url = '';
  String _slug = 'global';
  String _code = '';
  String _joinCode = '';
  String? _message;
  String? _roomId;
  String? _challengeId;
  Map<String, Object?>? _question;
  RoomSnapshot? _room;
  RoundClock? _clock;
  TournamentView? _tournament;
  String? _picked;
  String? _pickedItem;
  ({bool correct, int points})? _mine;
  var _hostedTournament = false;
  var _leagueKey = 0;
  var _expiredFor = '';
  Timer? _poll;
  Timer? _tick;
  List<HouseholdProfile> _profiles = const [];
  String _activeId = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final store = ref.read(progressStoreProvider);
    final url = await roomServerUrl(store);
    final slug = await store.readMeta(_slugMetaKey) ?? 'global';
    final profiles = await householdProfiles(store);
    final active = await store.readMeta('active_profile') ?? '';
    if (!mounted) return;
    _urlField.text = url;
    _slugField.text = slug;
    setState(() {
      _url = url;
      _slug = slug;
      _profiles = profiles;
      _activeId = active;
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    _tick?.cancel();
    _urlField.dispose();
    _slugField.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = switch (widget.mode) {
      'live-quiz' => 'Private live quiz',
      'church-tournament' => 'Church Tournament',
      _ => 'Challenge a Friend',
    };
    final room = _room;
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(tooltip: 'Back', onPressed: () => context.go('/'), icon: const Icon(Icons.arrow_back)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          const Text(
            'Household',
            style: TextStyle(fontWeight: FontWeight.w700, color: BibleColors.primary),
          ),
          const SizedBox(height: 4),
          Text(_householdLine, key: const Key('household-line')),
          const SizedBox(height: 8),
          const Text(
            'Active profile',
            style: TextStyle(fontWeight: FontWeight.w700, color: BibleColors.primary),
          ),
          const SizedBox(height: 4),
          Text(_activeName, key: const Key('active-profile')),
          const SizedBox(height: 8),
          const Text(
            'Answers stay hidden until the round closes. There is no chat.',
            key: Key('together-rule'),
            style: TextStyle(height: 1.35),
          ),
          const SizedBox(height: 8),
          if (_code.isEmpty)
            const Text('No room PIN yet.', key: Key('together-code'))
          else
            Semantics(
              label: 'Join code ${_code.split('').join(' ')}',
              excludeSemantics: true,
              child: Text(
                widget.mode == 'church-tournament' ? 'Join code $_code' : 'PIN $_code',
                key: const Key('together-code'),
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 2),
              ),
            ),
          const SizedBox(height: 12),
          const Text('Practice on this phone does not need a server. These rooms do. There are no prizes.'),
          const SizedBox(height: 12),
          TextField(
            key: const Key('server-url'),
            decoration: const InputDecoration(hintText: 'Room server address'),
            controller: _urlField,
            onChanged: (value) => _url = value,
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('group-slug'),
            decoration: const InputDecoration(hintText: 'Group (default: global)'),
            controller: _slugField,
            onChanged: (value) => _slug = value.trim().isEmpty ? 'global' : value.trim(),
          ),
          const SizedBox(height: 8),
          FilledButton(key: const Key('save-server'), onPressed: _saveUrl, child: const Text('Save address')),
          const SizedBox(height: 12),
          FilledButton(key: const Key('together-create'), onPressed: _create, child: Text(_createLabel)),
          const SizedBox(height: 8),
          TextField(
            key: const Key('join-code'),
            decoration: const InputDecoration(hintText: 'Join with a code'),
            onChanged: (value) => _joinCode = value,
          ),
          const SizedBox(height: 8),
          OutlinedButton(key: const Key('together-join'), onPressed: _join, child: const Text('Join')),
          if (widget.mode == 'church-tournament' && _tournament != null) _tournamentPane(_tournament!),
          if (room != null) _roomPane(room),
          if (widget.mode == 'challenge-a-friend' && _question != null) ...[
            const SizedBox(height: 12),
            Text(
              _question!['prompt'] as String? ?? '',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            for (final option in (_question!['options'] as List<Object?>? ?? const <Object?>[]))
              if (option is String)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: OutlinedButton(onPressed: () => _answerChallenge(option), child: Text(option)),
                ),
          ],
          if (_message != null) ...[
            const SizedBox(height: 12),
            Text(
              _message!,
              key: const Key('together-message'),
              style: const TextStyle(color: BibleColors.muted, height: 1.35),
            ),
          ],
          const SizedBox(height: 16),
          LeagueSection(key: ValueKey('league-$_slug-$_leagueKey'), slug: _slug),
        ],
      ),
    );
  }

  Widget _tournamentPane(TournamentView tournament) {
    final standings = tournament.standings;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        key: const Key('tournament-card'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tournament.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(
                tournament.started
                    ? 'Room ${tournament.roomCode ?? ''} is running. Players on the roster are already in it.'
                    : 'Share the join code. The fixture starts when the host presses start.',
                key: const Key('tournament-status'),
              ),
              const SizedBox(height: 8),
              Text('On the roster (${tournament.roster.length})', style: const TextStyle(fontWeight: FontWeight.w700)),
              for (final name in tournament.roster) Text(name),
              if (!tournament.started && _hostedTournament) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  key: const Key('tournament-start'),
                  onPressed: _startTournament,
                  child: const Text('Start fixture'),
                ),
              ],
              if (standings != null) ...[
                const SizedBox(height: 12),
                const Text('Final standings', style: TextStyle(fontWeight: FontWeight.w700)),
                Column(
                  key: const Key('tournament-standings'),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final row in standings)
                      Semantics(
                        container: true,
                        label: '${row.rank}. ${row.displayName}, ${row.points} points',
                        excludeSemantics: true,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 32,
                                child: Text('${row.rank}', style: const TextStyle(fontWeight: FontWeight.w800)),
                              ),
                              Expanded(child: Text(row.displayName)),
                              Text('${row.points} pts', style: const TextStyle(fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _roomPane(RoomSnapshot room) {
    final question = room.question;
    final clock = _clock;
    final now = DateTime.now();
    final standings = room.standings();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        key: const Key('room-card'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                switch (room.status) {
                  'lobby' || 'locked' => 'Waiting in room ${room.code}',
                  'playing' => room.open ? 'Question open' : 'Round closed',
                  _ => 'Quiz finished',
                },
                key: const Key('room-status'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text('${room.roster.length} in the room: ${room.roster.map((member) => member.displayName).join(', ')}'),
              if (room.youAreHost && (room.status == 'lobby' || room.status == 'locked')) ...[
                const SizedBox(height: 8),
                OutlinedButton(key: const Key('together-start'), onPressed: _startRoom, child: const Text('Start')),
              ],
              if (room.playing && question != null) ...[
                const SizedBox(height: 12),
                if (room.open && clock != null) _countdown(room, clock, now),
                const SizedBox(height: 8),
                Text(
                  question.prompt,
                  key: const Key('room-prompt'),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                for (final option in question.options)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: ChoiceTile(
                      key: Key('room-option-$option'),
                      label: option,
                      status: _optionStatus(option),
                      onTap: room.open && _picked == null && _pickedItem != question.itemId
                          ? () => _answerRoom(option)
                          : null,
                    ),
                  ),
                if (_mine != null && _pickedItem == question.itemId) ...[
                  const SizedBox(height: 8),
                  Text(
                    _mine!.correct ? 'Correct. +${_mine!.points} points.' : 'Not this one. 0 points.',
                    key: const Key('room-mine'),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _mine!.correct ? BibleColors.success : BibleColors.error,
                    ),
                  ),
                ],
                if (room.open && _picked != null) Text('${room.answered} answered. Waiting for the round to close.'),
                if (room.revealed && room.reference != null) ...[
                  const SizedBox(height: 8),
                  Text('Passage: ${room.reference}', key: const Key('room-reference')),
                ],
                if (room.youAreHost) ...[
                  const SizedBox(height: 8),
                  if (room.open)
                    OutlinedButton(
                      key: const Key('room-reveal'),
                      onPressed: () => _hostStep('reveal'),
                      child: const Text('Reveal now'),
                    )
                  else
                    OutlinedButton(
                      key: const Key('room-next'),
                      onPressed: () => _hostStep('next'),
                      child: const Text('Next question'),
                    ),
                ],
              ],
              if ((room.revealed || room.finished) && standings.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  room.finished ? 'Final points' : 'Points so far',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Column(
                  key: const Key('room-standings'),
                  children: [
                    for (final row in standings)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 32,
                              child: Text('${row.$1}', style: const TextStyle(fontWeight: FontWeight.w800)),
                            ),
                            Expanded(child: Text(row.$2)),
                            Text('${row.$3} pts', style: const TextStyle(fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _countdown(RoomSnapshot room, RoundClock clock, DateTime now) {
    final seconds = clock.secondsLeft(now);
    final worth = room.speed ? clock.pointsNow(now, room.rule) : flatPoints;
    return Semantics(
      label: 'Time left: $seconds seconds. A correct answer now is worth $worth points.',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.timer_outlined, size: 20, color: BibleColors.primary),
              const SizedBox(width: 6),
              Text(
                '${seconds}s',
                key: const Key('room-countdown'),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              Text(
                room.speed ? 'Worth $worth points now' : 'Worth $worth points',
                key: const Key('room-worth'),
                style: const TextStyle(fontWeight: FontWeight.w700, color: BibleColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(value: clock.fractionLeft(now), minHeight: 8, borderRadius: BorderRadius.circular(8)),
        ],
      ),
    );
  }

  ChoiceStatus _optionStatus(String option) => choiceStatus(option: option, selected: _picked, revealed: false);

  String get _activeName {
    for (final profile in _profiles) {
      if (profile.id == _activeId) return profile.name;
    }
    return 'This phone';
  }

  String get _householdLine {
    if (_profiles.isEmpty) return 'No other profiles on this phone.';
    return _profiles.map((profile) => profile.name).join(', ');
  }

  String get _createLabel => switch (widget.mode) {
    'live-quiz' => 'Host a room',
    'church-tournament' => 'Host a tournament',
    _ => 'Create a challenge',
  };

  Future<Map<String, Object?>?> _call(String method, String path, {Map<String, Object?>? body}) async {
    final store = ref.read(progressStoreProvider);
    final url = _url.trim().replaceAll(RegExp(r'/+$'), '');
    if (url.isEmpty) {
      setState(() => _message = 'Save a room server address first.');
      return null;
    }
    if (url != (await store.readMeta('server_url') ?? '').trim()) await store.writeMeta('server_url', url);
    await store.writeMeta(_slugMetaKey, _slug);
    try {
      return await serverCall(store, method, path, body: body, make: ref.read(roomApiFactoryProvider));
    } on RoomApiException catch (error) {
      if (mounted) setState(() => _message = error.message);
      return null;
    }
  }

  Future<void> _saveUrl() async {
    await ref.read(progressStoreProvider).writeMeta('server_url', _url.trim());
    await ref.read(progressStoreProvider).writeMeta(_slugMetaKey, _slug);
    if (!mounted) return;
    setState(() {
      _message = 'Address saved on this phone.';
      _leagueKey += 1;
    });
  }

  Future<String> _gameId() async {
    final catalogue = await _call('GET', '/v1/catalogue');
    final games = catalogue?['games'];
    if (games is List) {
      for (final game in games) {
        if (game is Map && game['live'] == true && game['hidden'] != true && game['kind'] == 'choose') {
          return game['id'] as String;
        }
      }
    }
    return 'true-false';
  }

  Future<void> _create() async {
    final slug = Uri.encodeComponent(_slug);
    if (widget.mode == 'live-quiz') {
      final gameId = await _gameId();
      final room = await _call(
        'POST',
        '/v1/tenants/$slug/rooms',
        body: {'gameId': gameId, 'questionCount': 3, 'cap': 8},
      );
      if (room == null) return;
      setState(() {
        _code = room['code'] as String? ?? '';
        _message = 'Room ready. Share the code, then press Start.';
      });
      await _watchRoom(room['roomId'] as String?);
    } else if (widget.mode == 'church-tournament') {
      final gameId = await _gameId();
      final reply = await _call(
        'POST',
        '/v1/tenants/$slug/tournaments',
        body: {'name': 'Youth night', 'gameId': gameId},
      );
      final view = reply == null ? null : TournamentView.parse(reply);
      if (view == null) return;
      _hostedTournament = true;
      _showTournament(view, note: 'Share the join code. No prizes.');
    } else {
      final challenge = await _call(
        'POST',
        '/v1/tenants/$slug/challenges',
        body: {'gameId': await _gameId(), 'questionCount': 1},
      );
      if (challenge == null) return;
      setState(() {
        _code = challenge['code'] as String? ?? '';
        _challengeId = challenge['challengeId'] as String?;
        _message = 'Share the code. The other score stays hidden until both finish.';
      });
    }
  }

  Future<void> _join() async {
    final slug = _slug;
    if (widget.mode == 'live-quiz') {
      final room = await _call('POST', '/v1/rooms/join', body: {'tenantSlug': slug, 'code': _joinCode});
      final snapshot = room == null ? null : RoomSnapshot.parse(room);
      if (snapshot == null) return;
      setState(() => _message = 'Joined the room.');
      _applyRoom(snapshot);
      _startPolling();
    } else if (widget.mode == 'church-tournament') {
      final reply = await _call('POST', '/v1/tournaments/join', body: {'tenantSlug': slug, 'code': _joinCode});
      final view = reply == null ? null : TournamentView.parse(reply);
      if (view == null) return;
      _hostedTournament = false;
      _showTournament(view, note: 'Joined the roster. No prizes.');
    } else {
      final challenge = await _call('POST', '/v1/challenges/join', body: {'tenantSlug': slug, 'code': _joinCode});
      if (challenge == null) return;
      final questions = challenge['questions'];
      final first = questions is List && questions.isNotEmpty ? questions.first : null;
      setState(() {
        if (first is Map) _question = first.map((key, value) => MapEntry(key.toString(), value));
        _challengeId = challenge['challengeId'] as String?;
        _message = 'Joined the challenge.';
      });
    }
  }

  void _showTournament(TournamentView view, {String? note}) {
    setState(() {
      _tournament = view;
      _code = view.code;
      if (note != null) _message = note;
    });
    _startPolling();
  }

  Future<void> _watchRoom(String? roomId) async {
    if (roomId == null) return;
    setState(() => _roomId = roomId);
    await _refreshRoom();
    _startPolling();
  }

  Future<void> _startRoom() async {
    final id = _roomId;
    if (id == null) return;
    final room = await _call('POST', '/v1/rooms/$id/start');
    final snapshot = room == null ? null : RoomSnapshot.parse(room);
    if (snapshot == null) return;
    setState(() => _message = 'Question open. The answer key stays on the server.');
    _applyRoom(snapshot);
  }

  Future<void> _hostStep(String step) async {
    final id = _roomId;
    if (id == null) return;
    await _call('POST', '/v1/rooms/$id/$step');
    await _refreshRoom();
  }

  Future<void> _startTournament() async {
    final id = _tournament?.id;
    if (id == null) return;
    final reply = await _call('POST', '/v1/tournaments/$id/start');
    final view = reply == null ? null : TournamentView.parse(reply);
    if (view == null) return;
    _showTournament(view, note: 'Fixture started. No prizes. Room ${view.roomCode ?? ''}.');
    await _refreshTournament();
    await _refreshRoom();
  }

  Future<void> _answerRoom(String option) async {
    final id = _roomId;
    final question = _room?.question;
    if (id == null || question == null) return;
    setState(() {
      _picked = option;
      _pickedItem = question.itemId;
    });
    final reply = await _call(
      'POST',
      '/v1/rooms/$id/answers',
      body: {
        'itemId': question.itemId,
        'answer': option,
        'requestId': 'phone-${DateTime.now().microsecondsSinceEpoch}',
      },
    );
    if (!mounted) return;
    if (reply == null) {
      setState(() {
        _picked = null;
        _pickedItem = null;
      });
      return;
    }
    setState(() {
      _mine = (correct: reply['correct'] == true, points: reply['points'] as int? ?? 0);
      _message = 'Recorded. Other answers stay hidden until the round closes.';
    });
  }

  Future<void> _answerChallenge(String option) async {
    final id = _challengeId;
    final question = _question;
    if (id == null || question == null) return;
    final reply = await _call(
      'POST',
      '/v1/challenges/$id/answers',
      body: {
        'itemId': question['itemId'],
        'answer': option,
        'requestId': 'phone-${DateTime.now().microsecondsSinceEpoch}',
      },
    );
    if (reply != null && mounted) setState(() => _message = 'Recorded. Answers stay hidden until the round closes.');
  }

  void _applyRoom(RoomSnapshot snapshot) {
    final previous = _room?.question?.itemId;
    final next = snapshot.question?.itemId;
    setState(() {
      _roomId = snapshot.roomId;
      _room = snapshot;
      _clock = RoundClock.from(snapshot, DateTime.now());
      if (snapshot.code.isNotEmpty) _code = snapshot.code;
      if (next != previous) {
        _picked = null;
        _pickedItem = null;
        _mine = null;
      }
      if (snapshot.yourCorrect != null && _pickedItem == null && next != null) {
        _pickedItem = next;
        _mine = (correct: snapshot.yourCorrect!, points: snapshot.yourPoints ?? 0);
      }
    });
  }

  void _startPolling() {
    _poll ??= Timer.periodic(_pollEvery, (_) => _refresh());
    _tick ??= Timer.periodic(_tickEvery, (_) => _onTick());
  }

  void _stopPolling() {
    _poll?.cancel();
    _tick?.cancel();
    _poll = null;
    _tick = null;
  }

  void _onTick() {
    final room = _room;
    final clock = _clock;
    if (!mounted || room == null || clock == null || !room.open) return;
    setState(() {});
    final key = '${room.roomId}:${room.question?.itemId}';
    if (clock.secondsLeft(DateTime.now()) == 0 && _expiredFor != key) {
      _expiredFor = key;
      _refreshRoom();
    }
  }

  Future<void> _refresh() async {
    if (_tournament != null) await _refreshTournament();
    await _refreshRoom();
    final room = _room;
    final tournament = _tournament;
    final roomDone = room == null || room.finished;
    final tournamentDone = tournament == null || tournament.standings != null;
    if (mounted && room == null && tournament == null) _stopPolling();
    if (mounted && roomDone && tournamentDone && (room != null || tournament != null)) _stopPolling();
  }

  Future<void> _refreshTournament() async {
    final id = _tournament?.id;
    if (id == null) return;
    final store = ref.read(progressStoreProvider);
    try {
      final reply = await serverCall(store, 'GET', '/v1/tournaments/$id', make: ref.read(roomApiFactoryProvider));
      final view = reply == null ? null : TournamentView.parse(reply);
      if (view == null || !mounted) return;
      setState(() => _tournament = view);
      if (view.roomId != null && _roomId != view.roomId) setState(() => _roomId = view.roomId);
    } on RoomApiException {
      return;
    }
  }

  Future<void> _refreshRoom() async {
    final id = _roomId;
    if (id == null) return;
    final store = ref.read(progressStoreProvider);
    try {
      final reply = await serverCall(store, 'GET', '/v1/rooms/$id', make: ref.read(roomApiFactoryProvider));
      final snapshot = reply == null ? null : RoomSnapshot.parse(reply);
      if (snapshot != null && mounted) _applyRoom(snapshot);
    } on RoomApiException {
      return;
    }
  }
}
