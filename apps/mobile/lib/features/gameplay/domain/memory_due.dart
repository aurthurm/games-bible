import 'finish_the_verse.dart';
import 'fsrs.dart';
import 'verse_scramble.dart';

/// A verse whose FSRS review time has passed, with the items that can rehearse it.
class DueVerse {
  const DueVerse({required this.verseId, required this.due, this.finishId, this.scrambleId});

  final String verseId;
  final int due;
  final String? finishId;
  final String? scrambleId;
}

/// Due verses, oldest due first. A verse with no live item in either pack is skipped.
List<DueVerse> dueVerses(
  Map<String, FsrsCard> cards,
  DateTime now, {
  FinishTheVersePack? finish,
  VerseScramblePack? scramble,
}) {
  final at = now.toUtc().millisecondsSinceEpoch;
  final finishByVerse = <String, String>{};
  for (final item in finish?.items ?? const <VerseQuestion>[]) {
    if (!item.withdrawn) finishByVerse.putIfAbsent(item.verseId, () => item.id);
  }
  final scrambleByVerse = <String, String>{};
  for (final item in scramble?.items ?? const <ScrambleVerse>[]) {
    if (!item.withdrawn) scrambleByVerse.putIfAbsent(item.verseId, () => item.id);
  }
  final due =
      [
        for (final entry in cards.entries)
          if (entry.value.dueAt(at) && (finishByVerse.containsKey(entry.key) || scrambleByVerse.containsKey(entry.key)))
            DueVerse(
              verseId: entry.key,
              due: entry.value.due,
              finishId: finishByVerse[entry.key],
              scrambleId: scrambleByVerse[entry.key],
            ),
      ]..sort((a, b) {
        final time = a.due.compareTo(b.due);
        return time != 0 ? time : a.verseId.compareTo(b.verseId);
      });
  return due;
}
