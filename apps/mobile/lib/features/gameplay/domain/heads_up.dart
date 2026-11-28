import 'dart:convert';
import 'dart:math';

const headsUpGameId = 'heads-up';
const headsUpRoundDuration = Duration(seconds: 60);
const headsUpSourceWhoAmI = 'who-am-i';
const headsUpSourceWhoSaidIt = 'who-said-it';

enum HeadsUpLevel {
  easy('Easy', 1),
  medium('Medium', 2),
  hard('Hard', 3),
  mixed('Mixed', null);

  const HeadsUpLevel(this.label, this.difficulty);

  final String label;
  final int? difficulty;
}

class HeadsUpCard {
  const HeadsUpCard({
    required this.id,
    required this.word,
    required this.hints,
    required this.source,
    required this.difficulty,
    this.reference = '',
  });

  final String id;
  final String word;
  final List<String> hints;
  final String source;
  final int difficulty;
  final String reference;
}

/// Cards from the raw JSON of the Who Am I and Who Said It packs, in any order.
///
/// Withdrawn items and hidden packs are skipped. Answers are unique, ignoring
/// case, and the easiest card wins when two share an answer.
List<HeadsUpCard> buildHeadsUpDeck(Iterable<String> rawPacks) {
  final byWord = <String, HeadsUpCard>{};
  for (final raw in rawPacks) {
    final pack = jsonDecode(raw);
    if (pack is! Map<String, dynamic> || pack['hidden'] == true) continue;
    final items = pack['items'];
    if (items is! List) continue;
    for (final item in items) {
      if (item is! Map<String, dynamic> || item['withdrawn'] == true || item['hidden'] == true) continue;
      final card = _whoAmICard(item) ?? _whoSaidItCard(item);
      if (card == null) continue;
      final key = card.word.toLowerCase();
      final kept = byWord[key];
      if (kept == null || card.difficulty < kept.difficulty) byWord[key] = card;
    }
  }
  return byWord.values.toList();
}

HeadsUpCard? _whoAmICard(Map<String, dynamic> item) {
  final id = item['id'];
  final identity = item['identity'];
  final clues = item['clues'];
  if (id is! String || identity is! String || identity.trim().isEmpty || clues is! List) return null;
  final spoken = [
    for (final clue in clues)
      if (clue is Map<String, dynamic> && clue['text'] is String && (clue['text'] as String).trim().isNotEmpty) clue,
  ];
  if (spoken.isEmpty) return null;
  final later = spoken.sublist(max(0, spoken.length - 2));
  final reference = later.last['reference'];
  return HeadsUpCard(
    id: id,
    word: identity.trim(),
    hints: [for (final clue in later) (clue['text'] as String).trim()],
    source: headsUpSourceWhoAmI,
    difficulty: _difficulty(item['difficulty']),
    reference: reference is String ? reference : '',
  );
}

HeadsUpCard? _whoSaidItCard(Map<String, dynamic> item) {
  final id = item['id'];
  final quotation = item['quotation'];
  final answer = item['answer'];
  if (id is! String || quotation is! String || quotation.trim().isEmpty || answer is! String || answer.trim().isEmpty) {
    return null;
  }
  final evidence = item['evidence'];
  final reference = evidence is Map<String, dynamic> ? evidence['reference'] : null;
  return HeadsUpCard(
    id: id,
    word: answer.trim(),
    hints: ['Said: "${quotation.trim()}"'],
    source: headsUpSourceWhoSaidIt,
    difficulty: _difficulty(item['difficulty']),
    reference: reference is String ? reference : '',
  );
}

int _difficulty(Object? value) => value is int && value >= 1 && value <= 3 ? value : 2;

List<HeadsUpCard> headsUpFilter(List<HeadsUpCard> deck, HeadsUpLevel level) {
  final difficulty = level.difficulty;
  return [
    for (final card in deck)
      if (difficulty == null || card.difficulty == difficulty) card,
  ];
}

List<HeadsUpCard> headsUpShuffle(List<HeadsUpCard> deck, int seed) => [...deck]..shuffle(Random(seed));

List<HeadsUpCard> headsUpDeal(List<HeadsUpCard> deck, HeadsUpLevel level, int seed) =>
    headsUpShuffle(headsUpFilter(deck, level), seed);

enum HeadsUpOutcome { correct, passed, timeout }

class HeadsUpResult {
  const HeadsUpResult({required this.card, required this.outcome});

  final HeadsUpCard card;
  final HeadsUpOutcome outcome;
}

enum HeadsUpPhase { ready, running, finished }

/// One timed round over a dealt deck. The round ends when time is up or the cards run out.
class HeadsUpRound {
  HeadsUpRound(List<HeadsUpCard> deck, {this.duration = headsUpRoundDuration})
    : _deck = List.unmodifiable(deck),
      _remaining = duration;

  final Duration duration;
  final List<HeadsUpCard> _deck;
  final List<HeadsUpResult> _results = [];
  Duration _remaining;
  var _phase = HeadsUpPhase.ready;
  var _index = 0;

  HeadsUpPhase get phase => _phase;
  Duration get remaining => _remaining;
  int get remainingSeconds => (_remaining.inMilliseconds / 1000).ceil();
  List<HeadsUpResult> get results => List.unmodifiable(_results);
  int get score => _results.where((result) => result.outcome == HeadsUpOutcome.correct).length;
  HeadsUpCard? get current => _phase == HeadsUpPhase.running ? _deck[_index] : null;

  void start() {
    if (_phase != HeadsUpPhase.ready) return;
    _phase = _deck.isEmpty || duration <= Duration.zero ? HeadsUpPhase.finished : HeadsUpPhase.running;
  }

  void correct() => _settle(HeadsUpOutcome.correct);

  void pass() => _settle(HeadsUpOutcome.passed);

  void tick(Duration elapsed) {
    if (_phase != HeadsUpPhase.running) return;
    _remaining = elapsed >= _remaining ? Duration.zero : _remaining - elapsed;
    if (_remaining == Duration.zero) {
      _settle(HeadsUpOutcome.timeout);
      _phase = HeadsUpPhase.finished;
    }
  }

  void _settle(HeadsUpOutcome outcome) {
    final card = current;
    if (card == null) return;
    _results.add(HeadsUpResult(card: card, outcome: outcome));
    _index += 1;
    if (_index >= _deck.length) _phase = HeadsUpPhase.finished;
  }
}
