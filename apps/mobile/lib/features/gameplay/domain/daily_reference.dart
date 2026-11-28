import 'finish_the_verse.dart';

const dailyReferenceGameId = 'daily-reference';

class ReferenceAttempt {
  const ReferenceAttempt({required this.book, required this.chapter, required this.verse});

  final String book;
  final int chapter;
  final int verse;
}

VerseQuestion dailyVerse(FinishTheVersePack pack, DateTime date) {
  final items = [for (final item in pack.items) if (!item.withdrawn) item];
  if (items.isEmpty) throw StateError('Finish the Verse has no verse for the daily reference');
  final index = (date.year * 1000 + date.month * 50 + date.day).abs() % items.length;
  return items[index];
}

/// A hint that narrows the last guess without giving the reference away on the first miss.
String referenceHint(VerseQuestion question, ReferenceAttempt guess) {
  final book = question.book ?? question.reference.split(' ').first;
  final parts = question.reference.split(RegExp(r'[: ]'));
  final chapter = int.tryParse(parts.length > 1 ? parts[parts.length - 2] : '') ?? 0;
  final verse = int.tryParse(parts.isEmpty ? '' : parts.last) ?? 0;
  if (guess.book != book) {
    return guess.book.compareTo(book) < 0 ? 'The book comes later in the Bible.' : 'The book comes earlier in the Bible.';
  }
  if (guess.chapter != chapter) {
    return guess.chapter < chapter ? 'Right book. The chapter is later.' : 'Right book. The chapter is earlier.';
  }
  if (guess.verse != verse) {
    return guess.verse < verse ? 'Right book and chapter. The verse is later.' : 'Right book and chapter. The verse is earlier.';
  }
  return 'That is the reference.';
}

bool referenceMatches(VerseQuestion question, ReferenceAttempt guess) => referenceHint(question, guess) == 'That is the reference.';
