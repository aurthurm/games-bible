import 'package:bible_games/features/gameplay/domain/clue_draft.dart';
import 'package:bible_games/features/home/household.dart';
import 'package:bible_games/features/progress/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a clue that names the answer is not a scored draft', () {
    expect(clueDraftProblem(clue: 'She says she will go.', target: 'Ruth'), isNull);
    expect(clueDraftProblem(clue: 'Ruth will go where you go.', target: 'Ruth'), contains('contains the answer'));
    expect(clueDraftProblem(clue: 'Too short', target: 'Ruth'), contains('at least'));
  });

  test('a parent pin gates a short profile and there is no chat record', () async {
    final store = MemoryProgressStore();
    expect(pinProblem('12'), contains('4 digit'));
    await store.writeMeta('parent_pin', pinHash('1234'));
    final problem = await saveHouseholdProfile(store, pin: '0000', name: 'Ada', level: 'short');
    expect(problem, contains('does not match'));
    expect(await saveHouseholdProfile(store, pin: '1234', name: 'Ada', level: 'short'), isNull);
    expect(await householdLevel(store), 'short');
    expect(await store.readMeta('clue_drafts'), isNull);
  });
}