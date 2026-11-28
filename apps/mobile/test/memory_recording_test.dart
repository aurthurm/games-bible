import 'dart:convert';
import 'dart:io';

import 'package:bible_games/features/gameplay/application/local_round_session.dart';
import 'package:bible_games/features/gameplay/application/play_session.dart';
import 'package:bible_games/features/gameplay/application/verse_scramble_session.dart';
import 'package:bible_games/features/gameplay/domain/finish_the_verse.dart';
import 'package:bible_games/features/gameplay/domain/local_round.dart';
import 'package:bible_games/features/gameplay/domain/verse_scramble.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';

LocalRoundPack _repairPack(String gameId) {
  return LocalRoundPack.fromJsonString(
    jsonEncode({
      'practiceOnly': true,
      'independentReview': false,
      'rightsStatus': 'test',
      'scoring': {'correct': 100, 'incorrect': 0},
      'blocked': <Object?>[],
      'games': [
        {
          'id': gameId,
          'title': 'Test game',
          'kind': 'choose',
          'roundSize': 1,
          'items': [
            for (var number = 1; number <= 5; number++)
              {
                'id': 'q$number',
                'prompt': 'Question $number',
                'options': ['Right $number', 'Wrong $number', 'Other $number', 'Else $number'],
                'answer': 'Right $number',
                'note': 'Note $number',
                'evidence': [
                  {'reference': 'Gen 1:$number', 'verseId': 'v$number', 'text': 'Verse text $number'},
                ],
              },
          ],
        },
      ],
    }),
  );
}

void main() {
  final finish = FinishTheVersePack.fromJsonString(File('assets/packs/finish_the_verse_v1.json').readAsStringSync());
  final scramble = VerseScramblePack.fromJsonString(File('assets/packs/verse_scramble_v1.json').readAsStringSync());

  test('Finish the Verse rates a clean answer Good, a hinted one Hard, and a miss Again', () async {
    final store = MemoryProgressStore();
    final session = PlaySession(pack: finish, store: store);
    final question = finish.items.firstWhere((item) => !item.withdrawn && item.kind == PromptKind.selectOne);
    session.beginPlaylist(question, seed: 3);
    session.selectOption(0, question.blanks.single.answer);
    await session.submit();
    final card = (await store.memoryCards())[question.verseId]!;
    expect(card.reps, 1);
    expect(card.lapses, 0);
    final review = (await store.pendingSyncEvents()).firstWhere((event) => event.payload['type'] == 'memory_review');
    expect(review.payload['verseId'], question.verseId);
    expect(review.payload['rating'], 3);

    final missed = MemoryProgressStore();
    final retry = PlaySession(pack: finish, store: missed);
    retry.beginPlaylist(question, seed: 3);
    final wrong = question.blanks.single.options.firstWhere((option) => option != question.blanks.single.answer);
    retry.selectOption(0, wrong);
    await retry.submit();
    expect((await missed.memoryCards())[question.verseId]!.lapses, 0);
    final miss = (await missed.pendingSyncEvents()).firstWhere((event) => event.payload['type'] == 'memory_review');
    expect(miss.payload['rating'], 1);
  });

  test('Verse Scramble records a review for the verse it dealt', () async {
    final store = MemoryProgressStore();
    final session = VerseScrambleSession(pack: scramble, store: store);
    final verse = scramble.items.firstWhere((item) => !item.withdrawn);
    session.beginPlaylist(verse, seed: 2);
    for (final token in verse.tokens) {
      session.moveToAnswer(token.id);
    }
    await session.submit();
    final card = (await store.memoryCards())[verse.verseId]!;
    expect(card.reps, 1);
  });

  test('Verse Repair records the verse of its evidence and other modes record none', () async {
    final store = MemoryProgressStore();
    final repair = LocalRoundSession(pack: _repairPack(verseRepairGameId), store: store);
    await repair.start(verseRepairGameId);
    final id = repair.state.current!.evidence.first.verseId;
    repair.select(repair.state.current!.answer);
    await repair.submit();
    expect((await store.memoryCards()).keys.toList(), [id]);

    final other = MemoryProgressStore();
    final plain = LocalRoundSession(pack: _repairPack('true-false'), store: other);
    await plain.start('true-false');
    plain.select(plain.state.current!.answer);
    await plain.submit();
    expect(await other.memoryCards(), isEmpty);
  });
}
