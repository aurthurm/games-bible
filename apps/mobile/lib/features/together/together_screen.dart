import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../design_system/bible_theme.dart';
import '../home/household.dart';
import 'room_api.dart';

class TogetherScreen extends ConsumerStatefulWidget {
  const TogetherScreen({super.key, required this.mode});

  final String mode;

  @override
  ConsumerState<TogetherScreen> createState() => _TogetherScreenState();
}

class _TogetherScreenState extends ConsumerState<TogetherScreen> {
  final _urlField = TextEditingController();
  String _url = '';
  String _token = '';
  String _code = '';
  String _joinCode = '';
  String? _message;
  String? _roomId;
  Map<String, Object?>? _question;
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
    final token = await store.readMeta('server_token') ?? '';
    final profiles = await householdProfiles(store);
    final active = await store.readMeta('active_profile') ?? '';
    if (!mounted) return;
    _urlField.text = url;
    setState(() {
      _url = url;
      _token = token;
      _profiles = profiles;
      _activeId = active;
    });
  }

  @override
  void dispose() {
    _urlField.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = switch (widget.mode) {
      'live-quiz' => 'Private live quiz',
      'church-tournament' => 'Church Tournament',
      _ => 'Challenge a Friend',
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(tooltip: 'Back', onPressed: () => context.go('/'), icon: const Icon(Icons.arrow_back)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          const Text('Household', style: TextStyle(fontWeight: FontWeight.w700, color: BibleColors.primary)),
          const SizedBox(height: 4),
          Text(_householdLine, key: const Key('household-line')),
          const SizedBox(height: 8),
          Text('Active profile', style: const TextStyle(fontWeight: FontWeight.w700, color: BibleColors.primary)),
          const SizedBox(height: 4),
          Text(_activeName, key: const Key('active-profile')),
          const SizedBox(height: 8),
          const Text(
            'Answers stay hidden until the round closes. There is no chat.',
            key: Key('together-rule'),
            style: TextStyle(height: 1.35),
          ),
          const SizedBox(height: 8),
          Text(_code.isEmpty ? 'No room PIN yet.' : 'PIN $_code', key: const Key('together-code')),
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
          if (widget.mode == 'live-quiz' && _roomId != null) ...[
            const SizedBox(height: 8),
            OutlinedButton(key: const Key('together-start'), onPressed: _startRoom, child: const Text('Start')),
          ],
          if (widget.mode == 'church-tournament' && _code.isNotEmpty) ...[
            const SizedBox(height: 8),
            OutlinedButton(key: const Key('tournament-start'), onPressed: _startTournament, child: const Text('Start fixture')),
          ],
          if (_question != null) ...[
            const SizedBox(height: 12),
            Text(_question!['prompt'] as String? ?? '', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            for (final option in (_question!['options'] as List<Object?>? ?? const <Object?>[]))
              if (option is String)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: OutlinedButton(
                    onPressed: () => _answer(option),
                    child: Text(option),
                  ),
                ),
          ],
          if (_message != null) ...[
            const SizedBox(height: 12),
            Text(_message!, key: const Key('together-message'), style: const TextStyle(color: BibleColors.muted, height: 1.35)),
          ],
        ],
      ),
    );
  }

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

  Future<RoomApi?> _api() async {
    final url = _url.trim().replaceAll(RegExp(r'/+$'), '');
    if (url.isEmpty) {
      setState(() => _message = 'Save a room server address first.');
      return null;
    }
    if (_token.isEmpty) {
      final created = await RoomApi(url).send('POST', '/v1/players', body: {'displayName': 'Guest'});
      _token = created['token'] as String? ?? '';
      await ref.read(progressStoreProvider).writeMeta('server_token', _token);
    }
    return RoomApi(url);
  }

  Future<void> _saveUrl() async {
    await ref.read(progressStoreProvider).writeMeta('server_url', _url.trim());
    setState(() => _message = 'Address saved on this phone.');
  }

  Future<void> _create() async {
    final api = await _api();
    if (api == null) return;
    try {
      if (widget.mode == 'live-quiz') {
        final room = await api.send('POST', '/v1/tenants/global/rooms', token: _token, body: {
          'gameId': 'bible-crossword',
          'questionCount': 1,
          'cap': 8,
        });
        setState(() {
          _code = room['code'] as String? ?? '';
          _roomId = room['roomId'] as String?;
          _message = 'Room ready. Answers stay hidden until reveal.';
        });
      } else if (widget.mode == 'church-tournament') {
        final tournament = await api.send('POST', '/v1/tenants/global/tournaments', token: _token, body: {
          'name': 'Youth night',
          'gameId': 'bible-crossword',
        });
        setState(() {
          _code = tournament['code'] as String? ?? '';
          _roomId = tournament['tournamentId'] as String?;
          _message = tournament['note'] as String? ?? 'No prizes.';
        });
      } else {
        final challenge = await api.send('POST', '/v1/tenants/global/challenges', token: _token, body: {
          'gameId': 'bible-crossword',
          'questionCount': 1,
        });
        setState(() {
          _code = challenge['code'] as String? ?? '';
          _roomId = challenge['challengeId'] as String?;
          _message = 'Share the code. The other score stays hidden until both finish.';
        });
      }
    } on RoomApiException catch (error) {
      setState(() => _message = error.message);
    }
  }

  Future<void> _join() async {
    final api = await _api();
    if (api == null) return;
    try {
      if (widget.mode == 'live-quiz') {
        final room = await api.send('POST', '/v1/rooms/join', token: _token, body: {
          'tenantSlug': 'global',
          'code': _joinCode,
        });
        _showQuestion(room['question']);
        setState(() {
          _roomId = room['roomId'] as String?;
          _message = 'Joined the room.';
        });
      } else if (widget.mode == 'church-tournament') {
        final tournament = await api.send('POST', '/v1/tournaments/join', token: _token, body: {
          'tenantSlug': 'global',
          'code': _joinCode,
        });
        setState(() {
          _roomId = tournament['tournamentId'] as String?;
          _message = 'Joined the roster. ${tournament['note']}';
        });
      } else {
        final challenge = await api.send('POST', '/v1/challenges/join', token: _token, body: {
          'tenantSlug': 'global',
          'code': _joinCode,
        });
        final questions = challenge['questions'];
        _showQuestion(questions is List && questions.isNotEmpty ? questions.first : null);
        setState(() {
          _roomId = challenge['challengeId'] as String?;
          _message = 'Joined the challenge.';
        });
      }
    } on RoomApiException catch (error) {
      setState(() => _message = error.message);
    }
  }

  Future<void> _startRoom() async {
    final api = await _api();
    if (api == null || _roomId == null) return;
    try {
      final room = await api.send('POST', '/v1/rooms/$_roomId/start', token: _token);
      _showQuestion(room['question']);
      setState(() => _message = 'Question open. The answer key stays on the server.');
    } on RoomApiException catch (error) {
      setState(() => _message = error.message);
    }
  }

  Future<void> _startTournament() async {
    final api = await _api();
    if (api == null || _roomId == null) return;
    try {
      final tournament = await api.send('POST', '/v1/tournaments/$_roomId/start', token: _token);
      setState(() => _message = 'Fixture started. No prizes. Room ${tournament['roomId']}.');
    } on RoomApiException catch (error) {
      setState(() => _message = error.message);
    }
  }

  Future<void> _answer(String option) async {
    final api = await _api();
    if (api == null || _roomId == null || _question == null) return;
    final path = widget.mode == 'live-quiz' ? '/v1/rooms/$_roomId/answers' : '/v1/challenges/$_roomId/answers';
    try {
      await api.send('POST', path, token: _token, body: {
        'itemId': _question!['itemId'],
        'answer': option,
        'requestId': 'phone-${DateTime.now().millisecondsSinceEpoch}',
      });
      setState(() => _message = 'Recorded. Answers stay hidden until the round closes.');
    } on RoomApiException catch (error) {
      setState(() => _message = error.message);
    }
  }

  void _showQuestion(Object? raw) {
    if (raw is Map) _question = raw.map((key, value) => MapEntry(key.toString(), value));
  }
}
