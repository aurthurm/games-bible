import 'dart:io';

import 'package:bible_games/features/gameplay/application/find_the_evidence_session.dart';
import 'package:bible_games/features/gameplay/domain/find_the_evidence.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final pack = FindTheEvidencePack.fromJsonString(
    File('assets/packs/find_the_evidence_v1.json').readAsStringSync(),
  );

  test('the pack is local practice and explanations stay off', () {
    expect(pack.practiceOnly, isTrue);
    expect(pack.independentReview, isFalse);
    expect(pack.explanationMode, isFalse);
    expect(pack.rightsStatus, 'unresolved-not-for-public-distribution');
    expect(pack.xpCorrect, evidenceXpCorrect);
    expect(pack.items.where((item) => item.withdrawn), isNotEmpty);
    expect(pack.items.where((item) => !item.withdrawn).every((item) => item.book != null), isTrue);
  });

  test('each active span is unique to the correct passage', () {
    for (final item in pack.items.where((item) => !item.withdrawn)) {
      final span = item.correct.span!;
      expect(item.correct.text.substring(item.correct.spanStart!, item.correct.spanEnd!), span);
      for (final passage in item.passages) {
        if (passage.passageId == item.correctPassageId) continue;
        expect(passage.text.contains(span), isFalse, reason: item.id);
        expect(passage.span, isNull);
      }
    }
  });

  test('the same seed deals the same claims and skips the withdrawn one', () {
    final first = evidenceSessionForSeed(pack, 3).map((item) => item.id).toList();
    expect(evidenceSessionForSeed(pack, 3).map((item) => item.id), first);
    expect(first, hasLength(3));
    for (var seed = 0; seed < 8; seed++) {
      final dealt = evidenceSessionForSeed(pack, seed);
      expect(dealt.any((item) => item.withdrawn), isFalse);
      expect(dealt.map((item) => item.id).toSet(), hasLength(3));
    }
  });

  test('passage order is stable and still contains the supporting verse', () {
    final item = pack.tryById('evidence-joseph-sold')!;
    final first = orderedPassages(item, 5).map((passage) => passage.passageId).toList();
    expect(orderedPassages(item, 5).map((passage) => passage.passageId), first);
    expect(first.toSet(), item.passages.map((passage) => passage.passageId).toSet());
  });

  test('choosing nothing is not scored, and the wrong passage scores 0', () async {
    final store = MemoryProgressStore();
    final session = FindTheEvidenceSession(pack: pack, store: store);
    await session.startNew();
    await session.submit();
    expect(session.state.pending, isNull);
    expect(session.state.notice, contains('Choose a passage'));

    final item = session.state.current!;
    final distractor = item.passages.firstWhere((passage) => passage.passageId != item.correctPassageId);
    session.select(distractor.passageId);
    await session.submit();
    expect(session.state.pending!.correct, isFalse);
    expect(session.state.pending!.xpGranted, 0);
    expect(await store.totalXp(), 0);
    final attempts = await store.attempts();
    expect(attempts.single.questionId, item.id);
    expect(attempts.single.gameId, findTheEvidenceGameId);
    expect(attempts.single.correct, isFalse);
    expect(attempts.single.hintUsed, isFalse);
    expect(await store.cleanRecallCount(), 0);
  });

  test('the supporting passage scores 100, and a second success adds nothing', () async {
    final store = MemoryProgressStore();
    final session = FindTheEvidenceSession(pack: pack, store: store);
    await session.startNew();
    final itemId = session.state.current!.id;
    session.select(session.state.current!.correctPassageId);
    await session.submit();
    expect(session.state.pending!.xpGranted, 100);

    store.namedSeeds[findTheEvidenceGameId] = 1;
    final again = FindTheEvidenceSession(pack: pack, store: store);
    await again.startNew();
    expect(again.state.current!.id, itemId);
    again.select(again.state.current!.correctPassageId);
    await again.submit();
    expect(again.state.pending!.duplicate, isTrue);
    expect(again.state.pending!.xpGranted, 0);
    expect(await store.totalXp(), 100);
  });

  test('a miss does not block a later correct passage', () async {
    final store = MemoryProgressStore();
    final session = FindTheEvidenceSession(pack: pack, store: store);
    await session.startNew();
    final itemId = session.state.current!.id;
    final distractor = session.state.current!.passages.firstWhere(
      (passage) => passage.passageId != session.state.current!.correctPassageId,
    );
    session.select(distractor.passageId);
    await session.submit();

    store.namedSeeds[findTheEvidenceGameId] = 1;
    final retry = FindTheEvidenceSession(pack: pack, store: store);
    await retry.startNew();
    expect(retry.state.current!.id, itemId);
    retry.select(retry.state.current!.correctPassageId);
    await retry.submit();
    expect(retry.state.pending!.xpGranted, 100);
    final attempts = await store.attempts();
    expect(attempts.map((attempt) => attempt.correct), [false, true]);
    expect(attempts.every((attempt) => attempt.questionId == itemId && !attempt.hintUsed), isTrue);
    expect(await store.cleanRecallCount(), 1);
  });

  test('resume keeps the selected passage', () async {
    final store = MemoryProgressStore();
    final session = FindTheEvidenceSession(pack: pack, store: store);
    await session.startNew();
    final itemId = session.state.current!.id;
    session.select(session.state.current!.correctPassageId);
    await session.pause();

    final restored = FindTheEvidenceSession(pack: pack, store: store);
    expect(await restored.resume(), isTrue);
    expect(restored.state.current!.id, itemId);
    expect(restored.state.selectedPassageId, restored.state.current!.correctPassageId);
    expect(restored.state.pending, isNull);
  });
}
