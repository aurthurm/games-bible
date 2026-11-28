import 'finish_the_verse.dart';

const memoryLadderGameId = 'memory-ladder';

/// Words of a verse for the ladder. A psalm heading is left off, and
/// brackets such as [is] are not part of the word the player types.
String ladderText(String text) {
  var cleaned = text.replaceAll('[', '').replaceAll(']', '');
  cleaned = cleaned.replaceFirst(RegExp(r'^A Psalm of [^.]+\.\s*'), '');
  return cleaned.trim();
}

List<String> ladderWords(String text) =>
    [for (final word in ladderText(text).split(RegExp(r'\s+'))) if (word.isNotEmpty) word];

String _fold(String value) => value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

/// The odd words (2nd, 4th, …) match what the player typed.
bool alternateWordsMatch(List<String> words, Map<int, String> typed) {
  for (var index = 1; index < words.length; index += 2) {
    if (_fold(typed[index] ?? '') != _fold(words[index])) return false;
  }
  return words.length > 1;
}

/// First letter of each word, in order. A leading punctuation mark is skipped.
String verseInitials(List<String> words) {
  final buffer = StringBuffer();
  for (final word in words) {
    final folded = _fold(word);
    if (folded.isEmpty) continue;
    buffer.write(folded[0]);
  }
  return buffer.toString();
}

bool initialsMatch(List<String> words, String typed) => _fold(typed) == verseInitials(words);

List<VerseQuestion> ladderVerses(FinishTheVersePack pack) {
  final seen = <String>{};
  final verses = <VerseQuestion>[];
  for (final item in pack.items) {
    if (item.withdrawn) continue;
    if (!seen.add(item.reference)) continue;
    verses.add(item);
  }
  return verses;
}
