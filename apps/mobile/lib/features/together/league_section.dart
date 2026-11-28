import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../design_system/bible_theme.dart';
import 'live_round.dart';
import 'room_api.dart';

/// Weekly XP ranks for one group, from GET /v1/tenants/:slug/league.
class LeagueSection extends ConsumerStatefulWidget {
  const LeagueSection({super.key, required this.slug});

  final String slug;

  @override
  ConsumerState<LeagueSection> createState() => _LeagueSectionState();
}

class _LeagueSectionState extends ConsumerState<LeagueSection> {
  LeagueView? _league;
  String? _problem;
  var _loading = true;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final reply = await serverCall(
        ref.read(progressStoreProvider),
        'GET',
        '/v1/tenants/${Uri.encodeComponent(widget.slug)}/league',
        make: ref.read(roomApiFactoryProvider),
      );
      if (!mounted) return;
      final league = reply == null ? null : LeagueView.parse(reply);
      setState(() {
        _league = league;
        _problem = reply == null
            ? 'Save a room server address to see the weekly league.'
            : (league == null ? 'The league could not be read.' : null);
        _loading = false;
      });
    } on RoomApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _problem = error.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final league = _league;
    return Card(
      key: const Key('league'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Weekly league', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                ),
                IconButton(
                  key: const Key('league-refresh'),
                  tooltip: 'Refresh the league',
                  onPressed: _loading ? null : _load,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            if (league != null) ...[
              Text(
                '${league.name} · ${league.week} · XP earned this week',
                key: const Key('league-week'),
                style: const TextStyle(color: BibleColors.muted),
              ),
              const SizedBox(height: 8),
              if (league.entries.isEmpty) const Text('Nobody has earned XP in this group yet.'),
              for (final entry in league.entries) _Row(entry: entry),
              if (!league.youListed && league.yourRank != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('You: rank ${league.yourRank} · ${league.yourXp} XP', key: const Key('league-you')),
                ),
            ] else if (_loading)
              const Text('Loading the league…')
            else if (_problem != null)
              Text(
                _problem!,
                key: const Key('league-problem'),
                style: const TextStyle(color: BibleColors.muted),
              ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.entry});

  final LeagueEntry entry;

  @override
  Widget build(BuildContext context) {
    final label = '${entry.rank}. ${entry.displayName}${entry.you ? ' (you)' : ''}, ${entry.xp} XP';
    return Semantics(
      container: true,
      label: label,
      excludeSemantics: true,
      child: Container(
        key: Key('league-row-${entry.rank}-${entry.displayName}'),
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
        margin: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(
          color: entry.you ? BibleColors.primarySoft : null,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 32,
              child: Text('${entry.rank}', style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
            Expanded(
              child: Text(
                entry.you ? '${entry.displayName} (you)' : entry.displayName,
                style: TextStyle(fontWeight: entry.you ? FontWeight.w800 : FontWeight.w500),
              ),
            ),
            Text('${entry.xp} XP', style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
