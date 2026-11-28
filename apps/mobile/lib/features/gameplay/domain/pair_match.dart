import 'who_am_i.dart';

const pairMatchGameId = 'pair-match';

class PairCard {
  const PairCard({required this.pairId, required this.face, required this.nameSide});

  final String pairId;
  final String face;
  final bool nameSide;
}

List<PairCard> pairDeck(WhoAmIPack pack) {
  final cards = <PairCard>[];
  for (final person in pack.items) {
    if (person.withdrawn || person.clues.isEmpty) continue;
    cards.add(PairCard(pairId: person.id, face: person.identity, nameSide: true));
    cards.add(PairCard(pairId: person.id, face: person.clues.first.text, nameSide: false));
    if (cards.length >= 12) break;
  }
  return cards;
}

bool pairMatches(PairCard first, PairCard second) => first.pairId == second.pairId && first.nameSide != second.nameSide;
