import 'dart:io';

import 'package:bible_games/features/gameplay/application/who_said_it_session.dart';
import 'package:bible_games/features/gameplay/domain/who_said_it.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final pack = WhoSaidPack.fromJsonString(File('assets/packs/who_said_it_v1.json').readAsStringSync());

  test('no portraits, and a verse that does not name the speaker is not dealt', () {
    expect(pack.portraits, isFalse);
    expect(pack.independentReview, isFalse);
    final round = whoSaidSessionForSeed(pack, 1);
    expect(round, hasLength(3));
    expect(round.map((item) => item.id), isNot(contains('said-she-believes')));
    expect(round.every((item) => !item.quotation.contains(item.answer)), isTrue);
    expect(round.every((item) => !item.note.contains(item.answer)), isTrue);
    expect(round.every((item) => item.evidence.text.contains(item.answer)), isTrue);
  });

  test('a correct speaker is 100, a miss is 0, and a second success adds nothing', () async {
    final store = MemoryProgressStore();
    final session = WhoSaidSession(pack: pack, store: store);
    await session.startNew();
    final item = session.state.current!;
    session.select(item.options.firstWhere((option) => option != item.answer));
    await session.submit();
    expect(session.state.pending!.correct, isFalse);
    expect(await store.totalXp(), 0);
    await session.continueRound();

    store.namedSeeds[whoSaidItGameId] = 1;
    final retry = WhoSaidSession(pack: pack, store: store);
    await retry.startNew();
    expect(retry.state.current!.id, item.id);
    retry.select(item.answer);
    await retry.submit();
    expect(retry.state.pending!.xpGranted, 100);

    store.namedSeeds[whoSaidItGameId] = 1;
    final again = WhoSaidSession(pack: pack, store: store);
    await again.startNew();
    again.select(item.answer);
    await again.submit();
    expect(again.state.pending!.duplicate, isTrue);
    expect(await store.totalXp(), 100);
  });

  test('pause returns to the same quotation', () async {
    final store = MemoryProgressStore();
    final session = WhoSaidSession(pack: pack, store: store);
    await session.startNew();
    final item = session.state.current!;
    session.select(item.answer);
    await session.pause();
    final restored = WhoSaidSession(pack: pack, store: store);
    expect(await restored.resume(), isTrue);
    expect(restored.state.current!.id, item.id);
    expect(restored.state.selected, item.answer);
  });
}
