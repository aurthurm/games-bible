/// A book is offered when the pack has at least this many active items in it.
const minItemsInBook = 3;

/// Book names with at least [minItemsInBook] items, in alphabetical order.
List<String> booksOnOffer(Iterable<String?> books) {
  final counts = <String, int>{};
  for (final book in books) {
    final name = book?.trim();
    if (name == null || name.isEmpty) continue;
    counts[name] = (counts[name] ?? 0) + 1;
  }
  final offered = [
    for (final entry in counts.entries)
      if (entry.value >= minItemsInBook) entry.key,
  ]..sort();
  return offered;
}

/// Empty [chosen] means the whole pack. `ot` and `nt` mean a testament.
const choiceOldTestament = 'ot';
const choiceNewTestament = 'nt';

const oldTestamentBooks = {
  'Genesis',
  'Exodus',
  'Leviticus',
  'Numbers',
  'Deuteronomy',
  'Joshua',
  'Judges',
  'Ruth',
  '1 Samuel',
  '2 Samuel',
  '1 Kings',
  '2 Kings',
  '1 Chronicles',
  '2 Chronicles',
  'Ezra',
  'Nehemiah',
  'Esther',
  'Job',
  'Psalm',
  'Proverbs',
  'Ecclesiastes',
  'Song of Solomon',
  'Isaiah',
  'Jeremiah',
  'Lamentations',
  'Ezekiel',
  'Daniel',
  'Hosea',
  'Joel',
  'Amos',
  'Obadiah',
  'Jonah',
  'Micah',
  'Nahum',
  'Habakkuk',
  'Zephaniah',
  'Haggai',
  'Zechariah',
  'Malachi',
};

bool isOldTestament(String? book) => book != null && oldTestamentBooks.contains(book);

/// Empty [chosen] means the whole pack.
bool inChosenBook(String? itemBook, String? chosen) {
  if (chosen == null || chosen.isEmpty) return true;
  if (chosen == choiceOldTestament) return isOldTestament(itemBook);
  if (chosen == choiceNewTestament) return itemBook != null && itemBook.isNotEmpty && !isOldTestament(itemBook);
  return itemBook == chosen;
}
