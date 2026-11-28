import 'package:material_ui/material_ui.dart';

import '../../design_system/bible_theme.dart';
import '../gameplay/domain/chapter_challenge.dart';
import '../gameplay/domain/connections.dart';
import '../gameplay/domain/daily_five.dart';
import '../gameplay/domain/find_the_evidence.dart';
import '../gameplay/domain/finish_the_verse.dart';
import '../gameplay/domain/heads_up.dart';
import '../gameplay/domain/local_round.dart';
import '../gameplay/domain/map_explorer.dart';
import '../gameplay/domain/name_that_book.dart';
import '../gameplay/domain/verse_scramble.dart';
import '../gameplay/domain/who_am_i.dart';
import '../gameplay/domain/who_said_it.dart';
import 'play_suggestion.dart';

/// Wide enough for two tiles on a 360 dp phone, with the next tile peeking.
const gameTileWidth = 148.0;

/// Same picture band on every tile. The files are all 1152 by 864.
const _shelfImageHeight = 96.0;

/// One offered game, with the home-screen facts a tile and its sheet need.
class ShelfGame {
  const ShelfGame({
    required this.game,
    required this.open,
    required this.finished,
    required this.plays,
    required this.questions,
  });

  final GameListing game;
  final bool open;
  final bool finished;
  final int plays;

  /// Active questions in this game. Null when the mode has no question pack.
  final int? questions;
}

/// Counts for every listed game that has a question pack.
Map<String, int> questionCounts({
  required FinishTheVersePack finish,
  required WhoAmIPack who,
  required VerseScramblePack scramble,
  required FindTheEvidencePack evidence,
  required ConnectionsPack connections,
  required ChapterPack chapter,
  required WhoSaidPack whoSaid,
  required NameThatBookPack books,
  required LocalRoundPack local,
}) {
  final counts = <String, int>{};
  for (final game in gameListings) {
    final count = questionsInGame(
      gameId: game.id,
      finish: finish,
      who: who,
      scramble: scramble,
      evidence: evidence,
      connections: connections,
      chapter: chapter,
      whoSaid: whoSaid,
      books: books,
      local: local,
    );
    if (count != null) counts[game.id] = count;
  }
  return counts;
}

/// Modes the packs mark as cut.
Set<String> hiddenGames(LocalRoundPack local, {ChapterPack? chapter}) => {
  for (final game in local.games)
    if (game.hidden) game.id,
  if (chapter != null && chapter.hidden) chapterGameId,
};

/// How many questions a shelf tile should show. Daily Bible Five is five steps.
int? questionsInGame({
  required String gameId,
  required FinishTheVersePack finish,
  required WhoAmIPack who,
  required VerseScramblePack scramble,
  required FindTheEvidencePack evidence,
  required ConnectionsPack connections,
  required ChapterPack chapter,
  required WhoSaidPack whoSaid,
  required NameThatBookPack books,
  required LocalRoundPack local,
}) {
  if (gameId == dailyFiveGameId) return 5;
  if (gameId == 'memory-ladder') return _kept(finish.items, (item) => item.withdrawn);
  if (gameId == 'daily-reference') return 1;
  if (gameId == mapExplorerGameId) return mapExplorerRoundSize;
  if (gameId == 'section-guess') return 6;
  if (gameId == 'pair-match') {
    final people = _kept(who.items, (item) => item.withdrawn);
    return people < 6 ? people : 6;
  }
  if (gameId == finishTheVerseGameId) return _kept(finish.items, (item) => item.withdrawn);
  if (gameId == whoAmIGameId) return _kept(who.items, (item) => item.withdrawn);
  if (gameId == verseScrambleGameId) return _kept(scramble.items, (item) => item.withdrawn);
  if (gameId == findTheEvidenceGameId) return _kept(evidence.items, (item) => item.withdrawn);
  if (gameId == connectionsGameId) return activeBoards(connections).length;
  if (gameId == chapterGameId) return activeChapters(chapter).length;
  if (gameId == whoSaidItGameId) return activeSayings(whoSaid).length;
  if (gameId == nameThatBookGameId) return activeBookItems(books).length;
  for (final game in local.games) {
    if (game.id == gameId) return game.active.length;
  }
  return null;
}

int _kept<T>(Iterable<T> items, bool Function(T item) withdrawn) {
  var count = 0;
  for (final item in items) {
    if (!withdrawn(item)) count += 1;
  }
  return count;
}

String shelfArt(String categoryId) => 'assets/illustrations/shelves/shelf-$categoryId.jpg';

String questionLabel(int count) => count == 1 ? '1 question' : '$count questions';

/// The sheet button for a tile whose key is [tileKey].
///
/// The tile keeps the catalogue key tests already look for. The sheet action
/// cannot reuse it, or the home screen would have two of the same key.
Key sheetActionKey(Key tileKey) {
  final value = tileKey is ValueKey<String> ? tileKey.value : '$tileKey';
  return Key('sheet-$value');
}

/// Category rows. An empty category, including one emptied by search, is omitted.
class GameShelves extends StatelessWidget {
  const GameShelves({
    super.key,
    required this.games,
    required this.query,
    required this.busy,
    required this.exactMemory,
    required this.onExactMemory,
    required this.onPrimary,
    required this.onSecondary,
  });

  final List<ShelfGame> games;
  final String query;
  final bool busy;
  final bool exactMemory;
  final ValueChanged<bool> onExactMemory;
  final Future<void> Function(ShelfGame tile) onPrimary;
  final Future<void> Function(ShelfGame tile) onSecondary;

  @override
  Widget build(BuildContext context) {
    final needle = query.trim().toLowerCase();
    final visible = [
      for (final tile in games)
        if (needle.isEmpty ||
            '${tile.game.title} ${tile.game.summary}'.toLowerCase().contains(
              needle,
            ))
          tile,
    ];
    final categories = categoriesOnOffer(visible.map((tile) => tile.game));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final category in categories) ...[
          Text(
            category.title,
            key: Key('heading-${category.id}'),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: BibleColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            key: Key('shelf-${category.id}'),
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (index, tile) in _indexed(
                  visible.where((tile) => tile.game.categoryId == category.id),
                )) ...[
                  if (index > 0) const SizedBox(width: 8),
                  _GameTile(
                    tile: tile,
                    busy: busy,
                    exactMemory: exactMemory,
                    onExactMemory: onExactMemory,
                    onPrimary: () => onPrimary(tile),
                    onSecondary: () => onSecondary(tile),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

Iterable<(int, ShelfGame)> _indexed(Iterable<ShelfGame> tiles) sync* {
  var index = 0;
  for (final tile in tiles) {
    yield (index, tile);
    index += 1;
  }
}

class _GameTile extends StatelessWidget {
  const _GameTile({
    required this.tile,
    required this.busy,
    required this.exactMemory,
    required this.onExactMemory,
    required this.onPrimary,
    required this.onSecondary,
  });

  final ShelfGame tile;
  final bool busy;
  final bool exactMemory;
  final ValueChanged<bool> onExactMemory;
  final VoidCallback onPrimary;
  final VoidCallback onSecondary;

  @override
  Widget build(BuildContext context) {
    final action = _primaryAction(tile);
    final scaler = MediaQuery.textScalerOf(context);
    final titleHeight = scaler.scale(15) * 1.2 * 2;
    final metaHeight = scaler.scale(12) * 1.25;
    final questions = tile.questions;
    return SizedBox(
      key: action.key,
      width: gameTileWidth,
      height: _shelfImageHeight + 8 + titleHeight + 4 + metaHeight + 10,
      child: Material(
        color: BibleColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: BibleColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: busy
              ? null
              : () => _openSheet(
                  context,
                  tile: tile,
                  busy: busy,
                  exactMemory: exactMemory,
                  onExactMemory: onExactMemory,
                  onPrimary: onPrimary,
                  onSecondary: onSecondary,
                ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: _shelfImageHeight,
                width: gameTileWidth,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      shelfArt(tile.game.categoryId),
                      fit: BoxFit.cover,
                      semanticLabel: '',
                    ),
                    if (questions != null)
                      Positioned(
                        left: 8,
                        bottom: 8,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: const Color(0xF21E1B2E),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            child: Text(
                              '$questions',
                              key: Key('count-${tile.game.id}'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                height: 1.1,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
                child: SizedBox(
                  height: titleHeight,
                  child: Text(
                    tile.game.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, height: 1.2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 4, 10, 0),
                child: SizedBox(
                  height: metaHeight,
                  child: Text(
                    _meta(tile),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                      color: BibleColors.primary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _meta(ShelfGame tile) {
  if (tile.open && tile.game.id == 'daily-five') return 'Today';
  if (tile.open) return 'Open round';
  if (tile.questions != null) return questionLabel(tile.questions!);
  if (tile.plays == 1) return '1 play';
  if (tile.plays > 1) return '${tile.plays} plays';
  return '';
}

void _openSheet(
  BuildContext context, {
  required ShelfGame tile,
  required bool busy,
  required bool exactMemory,
  required ValueChanged<bool> onExactMemory,
  required VoidCallback onPrimary,
  required VoidCallback onSecondary,
}) {
  final action = _primaryAction(tile);
  final extra = _extraAction(tile);
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: BibleColors.surface,
    barrierColor: const Color(0x731E1B2E),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return _StartSheet(
        tile: tile,
        action: action,
        extra: extra,
        busy: busy,
        exactMemory: exactMemory,
        onExactMemory: onExactMemory,
        onPrimary: () {
          Navigator.of(sheetContext).pop();
          onPrimary();
        },
        onSecondary: () {
          Navigator.of(sheetContext).pop();
          onSecondary();
        },
      );
    },
  );
}

class _StartSheet extends StatefulWidget {
  const _StartSheet({
    required this.tile,
    required this.action,
    required this.extra,
    required this.busy,
    required this.exactMemory,
    required this.onExactMemory,
    required this.onPrimary,
    required this.onSecondary,
  });

  final ShelfGame tile;
  final _PlayAction action;
  final _PlayAction? extra;
  final bool busy;
  final bool exactMemory;
  final ValueChanged<bool> onExactMemory;
  final VoidCallback onPrimary;
  final VoidCallback onSecondary;

  @override
  State<_StartSheet> createState() => _StartSheetState();
}

class _StartSheetState extends State<_StartSheet> {
  late var _exactMemory = widget.exactMemory;

  @override
  Widget build(BuildContext context) {
    final game = widget.tile.game;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                game.title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                game.summary,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.4,
                  color: BibleColors.muted,
                ),
              ),
              if (widget.tile.questions != null) ...[
                const SizedBox(height: 8),
                Text(
                  questionLabel(widget.tile.questions!),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, height: 1.3),
                ),
              ],
              if (game.id == finishTheVerseGameId) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _exactMemory
                            ? 'Exact memory is on.'
                            : 'Exact memory is off.',
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.3,
                          color: BibleColors.muted,
                        ),
                      ),
                    ),
                    Switch(
                      key: const Key('exact-memory'),
                      value: _exactMemory,
                      onChanged: widget.busy
                          ? null
                          : (value) {
                              setState(() => _exactMemory = value);
                              widget.onExactMemory(value);
                            },
                    ),
                  ],
                ),
                Text(
                  _exactMemory
                      ? 'Capitals and punctuation count. The play screen shows the full rule.'
                      : 'Practice ignores capitals and punctuation.',
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    color: BibleColors.muted,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                key: sheetActionKey(widget.action.key),
                onPressed: widget.busy ? null : widget.onPrimary,
                child: Text(widget.action.label),
              ),
              if (widget.extra != null)
                TextButton(
                  key: widget.extra!.key,
                  onPressed: widget.busy ? null : widget.onSecondary,
                  child: Text(widget.extra!.label),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlayAction {
  const _PlayAction(this.key, this.label);

  final Key key;
  final String label;
}

_PlayAction _primaryAction(ShelfGame tile) {
  final open = tile.open;
  final finished = tile.finished;
  switch (tile.game.id) {
    case dailyFiveGameId:
      return _PlayAction(const Key('daily-five'), open ? 'Continue' : 'Open');
    case finishTheVerseGameId:
      if (open) return const _PlayAction(Key('resume'), 'Resume this round');
      return _PlayAction(
        const Key('play-now'),
        finished ? 'Play again' : 'Play now',
      );
    case whoAmIGameId:
      if (open) return const _PlayAction(Key('who-resume'), 'Resume');
      return const _PlayAction(Key('who-am-i'), 'Play');
    case verseScrambleGameId:
      if (open) return const _PlayAction(Key('scramble-resume'), 'Resume');
      return const _PlayAction(Key('verse-scramble'), 'Play');
    case findTheEvidenceGameId:
      if (open) return const _PlayAction(Key('evidence-resume'), 'Resume');
      return const _PlayAction(Key('find-the-evidence'), 'Play');
    case connectionsGameId:
      if (open) return const _PlayAction(Key('connections-resume'), 'Resume');
      return const _PlayAction(Key('connections'), 'Play');
    case chapterGameId:
      if (open) return const _PlayAction(Key('chapter-resume'), 'Resume');
      return const _PlayAction(Key('chapter'), 'Play');
    case whoSaidItGameId:
      if (open) return const _PlayAction(Key('who-said-resume'), 'Resume');
      return const _PlayAction(Key('who-said-it'), 'Play');
    case nameThatBookGameId:
      if (open) return const _PlayAction(Key('book-resume'), 'Resume');
      return const _PlayAction(Key('name-that-book'), 'Play');
    case mapExplorerGameId:
      return const _PlayAction(Key(mapExplorerGameId), 'Play');
    case headsUpGameId:
      return const _PlayAction(Key(headsUpGameId), 'Play');
    default:
      if (localGameIds.contains(tile.game.id)) {
        return open
            ? _PlayAction(Key('${tile.game.id}-resume'), 'Resume')
            : _PlayAction(Key(tile.game.id), 'Play');
      }
      return const _PlayAction(Key('unknown-game'), 'Play');
  }
}

_PlayAction? _extraAction(ShelfGame tile) {
  if (tile.game.id == dailyFiveGameId) return null;
  if (tile.open) return _PlayAction(_restartKey(tile.game.id), 'Start over');
  if (tile.finished) {
    final label = tile.game.id == finishTheVerseGameId
        ? 'Round summary'
        : 'Summary';
    return _PlayAction(_summaryKey(tile.game.id), label);
  }
  return null;
}

Key _restartKey(String id) {
  if (localGameIds.contains(id)) return Key(id);
  switch (id) {
    case whoAmIGameId:
      return const Key('who-am-i');
    case verseScrambleGameId:
      return const Key('verse-scramble');
    case findTheEvidenceGameId:
      return const Key('find-the-evidence');
    case connectionsGameId:
      return const Key('connections');
    case chapterGameId:
      return const Key('chapter');
    case whoSaidItGameId:
      return const Key('who-said-it');
    case nameThatBookGameId:
      return const Key('name-that-book');
    default:
      return const Key('start-over');
  }
}

Key _summaryKey(String id) {
  switch (id) {
    case whoAmIGameId:
      return const Key('who-summary');
    case verseScrambleGameId:
      return const Key('scramble-summary');
    case findTheEvidenceGameId:
      return const Key('evidence-summary');
    case connectionsGameId:
      return const Key('connections-summary');
    case chapterGameId:
      return const Key('chapter-summary');
    case whoSaidItGameId:
      return const Key('who-said-summary');
    case nameThatBookGameId:
      return const Key('book-summary');
    default:
      return const Key('round-summary');
  }
}
