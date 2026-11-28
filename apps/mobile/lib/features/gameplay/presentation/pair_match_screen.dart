import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../design_system/bible_theme.dart';
import '../domain/pair_match.dart';

class PairMatchScreen extends ConsumerStatefulWidget {
  const PairMatchScreen({super.key});

  @override
  ConsumerState<PairMatchScreen> createState() => _PairMatchScreenState();
}

class _PairMatchScreenState extends ConsumerState<PairMatchScreen> {
  int? _first;
  final _open = <int>{};
  String? _notice;

  @override
  Widget build(BuildContext context) {
    final cards = pairDeck(ref.watch(whoPackProvider));
    final done = cards.isNotEmpty && _open.length == cards.length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pair match'),
        leading: IconButton(tooltip: 'Back', onPressed: () => context.go('/'), icon: const Icon(Icons.arrow_back)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Turn a name and its clue. A pair stays open. A miss turns both back.'),
            const SizedBox(height: 12),
            if (done)
              const Text('Every pair is matched.', key: Key('pairs-done'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            if (_notice != null) Text(_notice!, key: const Key('pairs-notice')),
            const SizedBox(height: 8),
            for (var index = 0; index < cards.length; index++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: OutlinedButton(
                  key: Key('pair-$index'),
                  onPressed: done || _open.contains(index) || _first == index
                      ? null
                      : () => _turn(index, cards),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: _open.contains(index) || _first == index ? BibleColors.primarySoft : null,
                  ),
                  child: Text(_open.contains(index) || _first == index ? cards[index].face : 'Card ${index + 1}'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _turn(int index, List<PairCard> cards) {
    final first = _first;
    if (first == null) {
      setState(() {
        _first = index;
        _notice = null;
      });
      return;
    }
    if (pairMatches(cards[first], cards[index])) {
      setState(() {
        _open.add(first);
        _open.add(index);
        _first = null;
        _notice = 'That pair matches.';
      });
      return;
    }
    setState(() {
      _first = null;
      _notice = 'Those two do not match.';
    });
  }
}
