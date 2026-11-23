import 'dart:io';

import 'package:bible_games/features/gameplay/application/name_that_book_session.dart';
import 'package:bible_games/features/gameplay/domain/name_that_book.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final pack = NameThatBookPack.fromJsonString(File('assets/packs/name_that_book_v1.json').readAsStringSync());

  test('the shown words do not name the book, and a giveaway line is not dealt', () {
    expect(pack.independentReview, isFalse);
    final round = nameThatBookSessionForSeed(pack, 1);
    expect(round, hasLength(3));
    expect(round.map((item) => item.id), isNot(contains('book-jonah-fish')));
    for (final item in round) {
      expect(item.quotation.toLowerCase().contains(item.answer.toLowerCase()), isFalse);
      expect(item.evidence.text.contains(item.quotation), isTrue);
    }
  });

  test('a correct book is 100, a miss is 0, and a second success adds nothing', () async {
    final store = MemoryProgressStore();
    final session = NameThatBookSession(pack: pack, store: store);
    await session.startNew();
    final item = session.state.current!;
    session.select(item.options.firstWhere((option) => option != item.answer));
    await session.submit();
    expect(session.state.pending!.correct, isFalse);
    expect(await store.totalXp(), 0);

    store.namedSeeds[nameThatBookGameId] = 1;
    final retry = NameThatBookSession(pack: pack, store: store);
    await retry.startNew();
    expect(retry.state.current!.id, item.id);
    retry.select(item.answer);
    await retry.submit();
    expect(retry.state.pending!.xpGranted, 100);

    store.namedSeeds[nameThatBookGameId] = 1;
    final again = NameThatBookSession(pack: pack, store: store);
    await again.startNew();
    again.select(item.answer);
    await again.submit();
    expect(again.state.pending!.duplicate, isTrue);
    expect(await store.totalXp(), 100);
  });
}
