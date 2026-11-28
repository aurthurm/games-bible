import 'dart:convert';
import 'dart:io';

import 'package:bible_games/features/gameplay/application/chapter_session.dart';
import 'package:bible_games/features/gameplay/domain/chapter_challenge.dart';
import 'package:bible_games/features/gameplay/domain/local_round.dart';
import 'package:bible_games/features/home/game_shelves.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final pack = ChapterPack.fromJsonString(File('assets/packs/who_knows_the_chapter_v1.json').readAsStringSync());

  test('the round is open book and a withdrawn chapter is not dealt', () {
    expect(pack.openBook, isTrue);
    expect(pack.independentReview, isFalse);
    final chapter = chapterForSeed(pack, 1);
    expect(chapter.withdrawn, isFalse);
    expect(activeChapters(pack).length, greaterThanOrEqualTo(8));
    expect(activeChapters(pack).map((item) => item.id), contains('psa-23'));
    for (final item in activeChapters(pack)) {
      expect(item.questions, hasLength(10), reason: item.id);
    }
    expect(chapter.verses, isNotEmpty);
    expect(chapter.questions.every((question) => !question.prompt.contains(question.answer)), isTrue);
    expect(activeChapters(pack).map((item) => item.id), isNot(contains('psa-23-closed')));
  });

  test('the pack root hidden flag decides whether the mode is on the shelves', () {
    final local = LocalRoundPack.fromJsonString(File('assets/packs/local_p2_v1.json').readAsStringSync());
    expect(pack.hidden, isFalse);
    expect(hiddenGames(local, chapter: pack), isEmpty);
    final raw = (jsonDecode(File('assets/packs/who_knows_the_chapter_v1.json').readAsStringSync()) as Map<String, Object?>)
      ..['hidden'] = true
      ..['hiddenReason'] = 'test';
    final cut = ChapterPack.fromJsonString(jsonEncode(raw));
    expect(cut.hidden, isTrue);
    expect(hiddenGames(local, chapter: cut), contains(chapterGameId));
    expect(hiddenGames(local), isNot(contains(chapterGameId)));
  });

  test('a correct answer is 100, a miss is 0, and a second success adds nothing', () async {
    final store = MemoryProgressStore();
    final session = ChapterSession(pack: pack, store: store);
    await session.startNew();
    final question = session.state.current!;
    session.select(question.options.firstWhere((option) => option != question.answer));
    await session.submit();
    expect(session.state.pending!.correct, isFalse);
    expect(session.state.pending!.xpGranted, 0);
    expect(await store.totalXp(), 0);

    await session.continueRound();
    store.namedSeeds[chapterGameId] = 1;
    final retry = ChapterSession(pack: pack, store: store);
    await retry.startNew();
    expect(retry.state.current!.id, question.id);
    retry.select(question.answer);
    await retry.submit();
    expect(retry.state.pending!.correct, isTrue);
    expect(retry.state.pending!.xpGranted, 100);
    expect(retry.state.pending!.selected, question.answer);
    expect(question.evidence.span, question.answer);

    store.namedSeeds[chapterGameId] = 1;
    final again = ChapterSession(pack: pack, store: store);
    await again.startNew();
    again.select(question.answer);
    await again.submit();
    expect(again.state.pending!.duplicate, isTrue);
    expect(again.state.pending!.xpGranted, 0);
    expect(await store.totalXp(), 100);
  });

  test('pause returns to the same question', () async {
    final store = MemoryProgressStore();
    final session = ChapterSession(pack: pack, store: store);
    await session.startNew();
    final question = session.state.current!;
    session.select(question.answer);
    await session.submit();
    await session.continueRound();
    await session.pause();
    final restored = ChapterSession(pack: pack, store: store);
    expect(await restored.resume(), isTrue);
    expect(restored.state.current!.id, isNot(question.id));
    expect(restored.state.index, 1);
  });
}
