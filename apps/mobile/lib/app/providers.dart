import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderException;

import '../features/gameplay/application/play_session.dart';
import '../features/gameplay/domain/chapter_challenge.dart';
import '../features/gameplay/domain/connections.dart';
import '../features/gameplay/domain/daily_five.dart';
import '../features/gameplay/domain/find_the_evidence.dart';
import '../features/gameplay/domain/local_round.dart';
import '../features/gameplay/domain/name_that_book.dart';
import '../features/gameplay/domain/who_said_it.dart';
import '../features/gameplay/domain/finish_the_verse.dart';
import '../features/gameplay/domain/verse_scramble.dart';
import '../features/gameplay/domain/who_am_i.dart';
import '../features/home/play_suggestion.dart';
import '../features/home/review_queue.dart';
import '../features/progress/progress_store.dart';
import '../features/sync/sync_service.dart';
import '../features/together/room_api.dart';

final packProvider = Provider<FinishTheVersePack>((ref) {
  throw StateError('FinishTheVersePack was not loaded');
});

final progressStoreProvider = Provider<ProgressStore>((ref) {
  throw StateError('ProgressStore was not opened');
});

/// Screen-axis acceleration in m/s² from the phone. Null where there is no sensor, and in tests unless one is faked.
final tiltSourceProvider = Provider<Stream<double>?>((ref) => null);

/// Set in main. Tests leave it empty, so no timers run behind them.
final syncServiceProvider = Provider<SyncService?>((ref) => null);

final roomApiFactoryProvider = Provider<RoomApiFactory>((ref) => RoomApi.new);

final whoPackProvider = Provider<WhoAmIPack>((ref) {
  throw StateError('WhoAmIPack was not loaded');
});

final scramblePackProvider = Provider<VerseScramblePack>((ref) {
  throw StateError('VerseScramblePack was not loaded');
});

final evidencePackProvider = Provider<FindTheEvidencePack>((ref) {
  throw StateError('FindTheEvidencePack was not loaded');
});

final connectionsPackProvider = Provider<ConnectionsPack>((ref) {
  throw StateError('ConnectionsPack was not loaded');
});

final chapterPackProvider = Provider<ChapterPack>((ref) {
  throw StateError('ChapterPack was not loaded');
});

final whoSaidPackProvider = Provider<WhoSaidPack>((ref) {
  throw StateError('WhoSaidPack was not loaded');
});

final nameThatBookPackProvider = Provider<NameThatBookPack>((ref) {
  throw StateError('NameThatBookPack was not loaded');
});

final localRoundPackProvider = Provider<LocalRoundPack>((ref) {
  throw StateError('LocalRoundPack was not loaded');
});

/// Active question counts for shelf tiles. Empty until the packs are loaded.
final questionCountsProvider = Provider<Map<String, int>>((ref) => const {});

/// Modes the packs mark as cut. The home shelves and suggestions skip them.
final hiddenGamesProvider = Provider<Set<String>>((ref) => const {});

final streakProvider = FutureProvider.autoDispose<StreakSummary>((ref) async {
  return dailyStreak(await ref.watch(progressStoreProvider).plays(), DateTime.now());
});

/// The app loads every pack before it starts. A test that loads only some gets no memory reviews from the rest.
T? _loaded<T>(Ref ref, Provider<T> provider) {
  try {
    return ref.read(provider);
  } on ProviderException {
    return null;
  }
}

final homeSnapshotProvider = FutureProvider<HomeSnapshot>((ref) async {
  final store = ref.watch(progressStoreProvider);
  final plays = await store.plays();
  final summary = summarizePlays(plays);
  final cards = await store.memoryCards();
  return HomeSnapshot(
    checkpoint: await store.loadCheckpoint(),
    whoHome: whoHomeFrom(await store.loadGameCheckpoint(whoAmIGameId)),
    scrambleHome: scrambleHomeFrom(await store.loadGameCheckpoint(verseScrambleGameId)),
    evidenceHome: evidenceHomeFrom(await store.loadGameCheckpoint(findTheEvidenceGameId)),
    connectionsHome: connectionsHomeFrom(await store.loadGameCheckpoint(connectionsGameId)),
    chapterHome: chapterHomeFrom(await store.loadGameCheckpoint(chapterGameId)),
    whoSaidHome: whoSaidHomeFrom(await store.loadGameCheckpoint(whoSaidItGameId)),
    bookHome: bookHomeFrom(await store.loadGameCheckpoint(nameThatBookGameId)),
    localHomes: {
      for (final id in localGameIds) id: localHomePhase(await store.loadGameCheckpoint(id)),
    },
    totalXp: await store.totalXp(),
    cleanRecalls: await store.cleanRecallCount(),
    reviewQueue: mergeReviews(
      dueReviews(await store.attempts(), DateTime.now()),
      cards.isEmpty
          ? const []
          : memoryReviews(
              cards,
              DateTime.now(),
              finish: _loaded(ref, packProvider),
              scramble: _loaded(ref, scramblePackProvider),
            ),
    ),
    playCounts: summary.counts,
    lastPlayedAt: summary.lastPlayedAt,
    dailyCheckpoint: await store.loadGameCheckpoint(dailyFiveGameId),
    streak: dailyStreak(plays, DateTime.now()),
  );
});

class HomeSnapshot {
  const HomeSnapshot({
    required this.checkpoint,
    required this.whoHome,
    required this.scrambleHome,
    required this.evidenceHome,
    required this.connectionsHome,
    required this.chapterHome,
    required this.whoSaidHome,
    required this.bookHome,
    required this.localHomes,
    required this.totalXp,
    required this.cleanRecalls,
    required this.reviewQueue,
    required this.playCounts,
    required this.lastPlayedAt,
    required this.dailyCheckpoint,
    this.streak = StreakSummary.none,
  });

  final SessionCheckpoint? checkpoint;
  final WhoHome whoHome;
  final ScrambleHome scrambleHome;
  final EvidenceHome evidenceHome;
  final ConnectionsHome connectionsHome;
  final ChapterHome chapterHome;
  final WhoSaidHome whoSaidHome;
  final BookHome bookHome;
  final Map<String, String> localHomes;
  final int totalXp;
  final int cleanRecalls;
  final List<QueuedReview> reviewQueue;
  final Map<String, int> playCounts;
  final Map<String, String> lastPlayedAt;
  final String? dailyCheckpoint;
  final StreakSummary streak;
}

class PlayController extends Notifier<PlayViewState> {
  PlaySession? _session;

  PlaySession get _live {
    return _session ??= PlaySession(
      pack: ref.read(packProvider),
      store: ref.read(progressStoreProvider),
    );
  }

  @override
  PlayViewState build() => PlayViewState.idle();

  Future<void> startNew({required bool exactMemory, String? book}) async {
    await _live.startNew(exactMemory: exactMemory, book: book);
    state = _live.state;
    ref.invalidate(homeSnapshotProvider);
  }

  Future<bool> startReview(List<String> questionIds, {String? book}) async {
    final started = await _live.startReview(questionIds, book: book);
    state = _live.state;
    if (started) ref.invalidate(homeSnapshotProvider);
    return started;
  }

  void beginPlaylist(VerseQuestion question, {required int seed}) {
    _live.beginPlaylist(question, seed: seed);
    state = _live.state;
  }

  Future<bool> resume() async {
    final restored = await _live.resume();
    state = _live.state;
    return restored;
  }

  Future<void> useHint() async {
    await _live.useHint();
    state = _live.state;
  }

  void selectOption(int blankIndex, String option) {
    _live.selectOption(blankIndex, option);
    state = _live.state;
  }

  void setTyped(String value) {
    _live.setTyped(value);
    state = _live.state;
  }

  Future<void> submit() async {
    await _live.submit();
    state = _live.state;
    ref.invalidate(homeSnapshotProvider);
  }

  Future<void> continueRound() async {
    await _live.continueRound();
    state = _live.state;
  }

  Future<void> pause() async {
    await _live.pause();
    state = _live.state;
    ref.invalidate(homeSnapshotProvider);
  }
}

final playControllerProvider = NotifierProvider<PlayController, PlayViewState>(
  PlayController.new,
);

Future<FinishTheVersePack> loadBundledPack() async {
  final raw = await rootBundle.loadString('assets/packs/finish_the_verse_v1.json');
  return FinishTheVersePack.fromJsonString(raw);
}

Future<WhoAmIPack> loadWhoAmIPack() async {
  final raw = await rootBundle.loadString('assets/packs/who_am_i_v1.json');
  return WhoAmIPack.fromJsonString(raw);
}

Future<VerseScramblePack> loadVerseScramblePack() async {
  final raw = await rootBundle.loadString('assets/packs/verse_scramble_v1.json');
  return VerseScramblePack.fromJsonString(raw);
}

Future<FindTheEvidencePack> loadFindTheEvidencePack() async {
  final raw = await rootBundle.loadString('assets/packs/find_the_evidence_v1.json');
  return FindTheEvidencePack.fromJsonString(raw);
}

Future<ConnectionsPack> loadConnectionsPack() async {
  final raw = await rootBundle.loadString('assets/packs/bible_connections_v1.json');
  return ConnectionsPack.fromJsonString(raw);
}

Future<ChapterPack> loadChapterPack() async {
  final raw = await rootBundle.loadString('assets/packs/who_knows_the_chapter_v1.json');
  return ChapterPack.fromJsonString(raw);
}

Future<WhoSaidPack> loadWhoSaidPack() async {
  final raw = await rootBundle.loadString('assets/packs/who_said_it_v1.json');
  return WhoSaidPack.fromJsonString(raw);
}

Future<NameThatBookPack> loadNameThatBookPack() async {
  final raw = await rootBundle.loadString('assets/packs/name_that_book_v1.json');
  return NameThatBookPack.fromJsonString(raw);
}

Future<LocalRoundPack> loadLocalRoundPack() async {
  final first = LocalRoundPack.fromJsonString(await rootBundle.loadString('assets/packs/remaining_p1_v1.json'));
  final second = LocalRoundPack.fromJsonString(await rootBundle.loadString('assets/packs/local_p2_v1.json'));
  final scenes = LocalRoundPack.fromJsonString(await rootBundle.loadString('assets/packs/draft_scenes_v1.json'));
  final rest = LocalRoundPack.fromJsonString(await rootBundle.loadString('assets/packs/remaining_modes_v1.json'));
  return first.merge(second).merge(scenes).merge(rest);
}
