import '../gameplay/domain/chapter_challenge.dart';
import '../gameplay/domain/connections.dart';
import '../gameplay/domain/daily_five.dart';
import '../gameplay/domain/find_the_evidence.dart';
import '../gameplay/domain/heads_up.dart';
import '../gameplay/domain/local_round.dart';
import '../gameplay/domain/map_explorer.dart';
import '../gameplay/domain/name_that_book.dart';
import '../gameplay/domain/party.dart';
import '../gameplay/domain/who_said_it.dart';
import '../gameplay/domain/finish_the_verse.dart';
import '../gameplay/domain/verse_scramble.dart';
import '../gameplay/domain/who_am_i.dart';
import '../progress/progress_store.dart';
import 'review_queue.dart';

const allGamesCategory = 'all';
const categoryToday = 'today';
const categoryRecall = 'recall';
const categoryPeople = 'people';
const categoryOrder = 'order';
const categoryEvidence = 'evidence';
const categoryGroups = 'groups';
const categoryWords = 'words';

/// Catalogue order. A category with no offered game stays off the screen.
const gameCategories = <GameCategory>[
  GameCategory(id: categoryToday, title: 'Today'),
  GameCategory(id: categoryRecall, title: 'Recall'),
  GameCategory(id: categoryPeople, title: 'People'),
  GameCategory(id: categoryOrder, title: 'Order'),
  GameCategory(id: categoryEvidence, title: 'Evidence'),
  GameCategory(id: categoryGroups, title: 'Groups'),
  GameCategory(id: categoryWords, title: 'Words'),
];

/// The games that can actually be played.
///
/// A suggestion never names a mode that is not in this list. Locked, preview,
/// and unreleased catalogue entries are not offered. Empty categories are
/// hidden until a game is added to them.
final gameListings = <GameListing>[
  GameListing(
    id: dailyFiveGameId,
    title: 'Daily Bible Five',
    summary: 'Five short steps from the four games, for this date only.',
    categoryId: categoryToday,
  ),
  GameListing(
    id: finishTheVerseGameId,
    title: 'Finish the Verse',
    summary: 'Fill the missing words, then read the verse.',
    categoryId: categoryRecall,
  ),
  GameListing(
    id: whoAmIGameId,
    title: 'Who Am I?',
    summary: 'Name the person from up to five clues. No portrait.',
    categoryId: categoryPeople,
  ),
  GameListing(
    id: verseScrambleGameId,
    title: 'Verse Scramble',
    summary: 'Put the tiles back in verse order.',
    categoryId: categoryOrder,
  ),
  GameListing(
    id: findTheEvidenceGameId,
    title: 'Find the Evidence',
    summary: 'Choose the passage that supports the claim.',
    categoryId: categoryEvidence,
  ),
  GameListing(
    id: connectionsGameId,
    title: 'Bible Connections',
    summary: 'Sort sixteen words into four named groups.',
    categoryId: categoryGroups,
  ),
  GameListing(
    id: chapterGameId,
    title: 'Who Knows the Chapter?',
    summary: 'Read one chapter, then answer from it. The chapter stays on screen.',
    categoryId: categoryRecall,
  ),
  GameListing(
    id: whoSaidItGameId,
    title: 'Who Said It?',
    summary: 'Read the words, then name the speaker. No portrait.',
    categoryId: categoryPeople,
  ),
  GameListing(
    id: nameThatBookGameId,
    title: 'Name That Book',
    summary: 'Read a line that does not name its book, then choose the book.',
    categoryId: categoryRecall,
  ),
  const GameListing(
    id: 'memory-ladder',
    title: 'Memory ladder',
    summary: 'Read a verse, hide every other word, then recall it from the first letters.',
    categoryId: categoryRecall,
  ),
  const GameListing(
    id: 'daily-reference',
    title: 'Daily reference',
    summary: 'One verse today. Five guesses at its book, chapter, and verse.',
    categoryId: categoryRecall,
  ),
  const GameListing(
    id: 'section-guess',
    title: 'Section guess',
    summary: 'Read a verse and name its part of the Bible: Law, History, Poetry, Prophets, Gospels, or Letters.',
    categoryId: categoryRecall,
  ),
  const GameListing(
    id: 'pair-match',
    title: 'Pair match',
    summary: 'Turn a name and the clue that belongs to it. One person can finish the board.',
    categoryId: categoryPeople,
  ),
  const GameListing(
    id: mapExplorerGameId,
    title: 'Map Explorer',
    summary: 'Tap where a Bible place is on the map. Closer guesses score more, then read the passage.',
    categoryId: categoryEvidence,
  ),
  const GameListing(
    id: headsUpGameId,
    title: 'Heads Up',
    summary: 'One phone, 60 seconds. Hold it up, the others give hints, and you guess the Bible person.',
    categoryId: categoryPeople,
  ),
  for (final game in localGames)
    GameListing(id: game.id, title: game.title, summary: game.summary, categoryId: game.categoryId),
  const GameListing(
    id: 'clue-creator',
    title: 'Clue Creator',
    summary: 'Write a clue on this phone. It is saved as a draft and scores no XP.',
    categoryId: categoryPeople,
  ),
];

final suggestionEngineIds = <String>[
  finishTheVerseGameId,
  whoAmIGameId,
  verseScrambleGameId,
  findTheEvidenceGameId,
  connectionsGameId,
  chapterGameId,
  whoSaidItGameId,
  nameThatBookGameId,
  for (final id in localGameIds)
    if (!partyGameIds.contains(id)) id,
];

class GameCategory {
  const GameCategory({required this.id, required this.title});

  final String id;
  final String title;
}

class GameListing {
  const GameListing({
    required this.id,
    required this.title,
    required this.summary,
    required this.categoryId,
  });

  final String id;
  final String title;
  final String summary;
  final String categoryId;
}

/// Categories that contain at least one offered game, in catalogue order.
List<GameCategory> categoriesOnOffer(Iterable<GameListing> games) {
  final used = {for (final game in games) game.categoryId};
  return [for (final category in gameCategories) if (used.contains(category.id)) category];
}

/// [allGamesCategory] keeps the catalogue order. Any other id returns that category only.
List<GameListing> gamesForCategory(Iterable<GameListing> games, String categoryId) {
  if (categoryId == allGamesCategory) return [for (final game in games) game];
  return [for (final game in games) if (game.categoryId == categoryId) game];
}

/// A heading is worth showing once a category holds more than one game.
List<GameCategory> categoryHeadings(Iterable<GameListing> games) {
  return [
    for (final category in categoriesOnOffer(games))
      if (gamesForCategory(games, category.id).length > 1) category,
  ];
}

class PlaySummary {
  const PlaySummary({required this.counts, required this.lastPlayedAt});

  final Map<String, int> counts;
  final Map<String, String> lastPlayedAt;
}

class NextPlay {
  const NextPlay({required this.gameId, required this.reason, required this.resume});

  final String gameId;
  final String reason;
  final bool resume;

  String get title {
    if (gameId == reviewPlayId) return 'Review';
    return gameListings.firstWhere((game) => game.id == gameId).title;
  }
}

/// Counts settled plays and keeps the latest timestamp for each game.
PlaySummary summarizePlays(Iterable<PlayRecord> records) {
  final counts = <String, int>{};
  final last = <String, String>{};
  for (final record in records) {
    counts[record.gameId] = (counts[record.gameId] ?? 0) + 1;
    final previous = last[record.gameId];
    if (previous == null || record.playedAt.compareTo(previous) > 0) {
      last[record.gameId] = record.playedAt;
    }
  }
  return PlaySummary(counts: Map.unmodifiable(counts), lastPlayedAt: Map.unmodifiable(last));
}

/// Today's unfinished trail is the only daily round that can be resumed.
bool dailyRoundIsOpen({String? trailDate, bool? completed, required String today}) {
  if (trailDate == null || completed == null) return false;
  return trailDate == today && !completed;
}

/// A finished trail counts only for the date it was played.
bool dailyIsDoneToday({String? trailDate, bool? completed, required String today}) {
  if (trailDate == null || completed == null) return false;
  return trailDate == today && completed;
}

/// What to offer next from games already played on this device.
///
/// An open round comes first, the most recently touched one if several are
/// open. A review queue comes before another catalogue game. Otherwise
/// today's five is offered until it is finished. After that, the engine
/// with the fewest settled plays is offered. A tie goes to the one left
/// longest, and a game that has never been played comes before one that has.
NextPlay suggestNextPlay({
  required Map<String, int> playCounts,
  required Map<String, String> lastPlayedAt,
  required Set<String> inProgress,
  required bool dailyDoneToday,
  Iterable<QueuedReview> queued = const [],
  Set<String> hidden = const {},
}) {
  final known = {for (final game in gameListings) if (!hidden.contains(game.id)) game.id};
  final engines = [for (final id in suggestionEngineIds) if (!hidden.contains(id)) id];
  final open = [for (final id in inProgress) if (known.contains(id)) id];
  if (open.isNotEmpty) {
    open.sort((a, b) {
      final newer = _newerFirst(lastPlayedAt[a], lastPlayedAt[b]);
      if (newer != 0) return newer;
      return _catalogIndex(a).compareTo(_catalogIndex(b));
    });
    return NextPlay(gameId: open.first, reason: 'This round is still open.', resume: true);
  }
  final waiting = queued.length;
  if (waiting > 0) {
    final reason = waiting == 1
        ? '1 verse is waiting for another try.'
        : '$waiting verses are waiting for another try.';
    return NextPlay(gameId: reviewPlayId, reason: reason, resume: false);
  }
  if (!dailyDoneToday) {
    final anyPlay = playCounts.values.any((count) => count > 0);
    return NextPlay(
      gameId: dailyFiveGameId,
      reason: anyPlay ? "Today's five is still open." : 'A short mix of the four games.',
      resume: false,
    );
  }
  final ranked = [...engines]..sort((a, b) {
    final count = (playCounts[a] ?? 0).compareTo(playCounts[b] ?? 0);
    if (count != 0) return count;
    final older = _olderFirst(lastPlayedAt[a], lastPlayedAt[b]);
    if (older != 0) return older;
    return _catalogIndex(a).compareTo(_catalogIndex(b));
  });
  final chosen = ranked.first;
  final count = playCounts[chosen] ?? 0;
  final others = engines.where((id) => id != chosen).map((id) => playCounts[id] ?? 0);
  final leastOther = others.reduce((left, right) => left < right ? left : right);
  final reason = count == 0
      ? 'You have not tried this one yet.'
      : count < leastOther
      ? 'You have played this less than the others.'
      : 'It has been the longest since you played this.';
  return NextPlay(gameId: chosen, reason: reason, resume: false);
}

int _catalogIndex(String id) => gameListings.indexWhere((game) => game.id == id);

/// Missing timestamps are older than any recorded play.
int _olderFirst(String? a, String? b) {
  if (a == null && b == null) return 0;
  if (a == null) return -1;
  if (b == null) return 1;
  return a.compareTo(b);
}

int _newerFirst(String? a, String? b) => _olderFirst(b, a);
