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

/// Empty [chosen] means the whole pack.
bool inChosenBook(String? itemBook, String? chosen) {
  if (chosen == null || chosen.isEmpty) return true;
  return itemBook == chosen;
}
