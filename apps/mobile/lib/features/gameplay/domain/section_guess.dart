import '../../home/book_choice.dart';
import 'finish_the_verse.dart';

const sectionGuessGameId = 'section-guess';

class SectionQuestion {
  const SectionQuestion({
    required this.id,
    required this.prompt,
    required this.options,
    required this.answer,
    required this.note,
  });

  final String id;
  final String prompt;
  final List<String> options;
  final String answer;
  final String note;
}

const sectionOptions = ['Law', 'History', 'Poetry', 'Prophets', 'Gospels', 'Letters'];

String bibleSection(String? book) {
  const law = {'Genesis', 'Exodus', 'Leviticus', 'Numbers', 'Deuteronomy'};
  const history = {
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
    'Acts',
  };
  const poetry = {'Job', 'Psalm', 'Proverbs', 'Ecclesiastes', 'Song of Solomon'};
  const gospels = {'Matthew', 'Mark', 'Luke', 'John'};
  if (law.contains(book)) return 'Law';
  if (history.contains(book)) return 'History';
  if (poetry.contains(book)) return 'Poetry';
  if (gospels.contains(book)) return 'Gospels';
  if (isOldTestament(book)) return 'Prophets';
  return 'Letters';
}

/// One question per section that the pack can actually prove.
List<SectionQuestion> sectionQuestions(FinishTheVersePack pack) {
  final seen = <String>{};
  final questions = <SectionQuestion>[];
  for (final item in pack.items) {
    if (item.withdrawn || item.book == null) continue;
    final section = bibleSection(item.book);
    if (!seen.add(section)) continue;
    questions.add(
      SectionQuestion(
        id: 'section-${item.id}',
        prompt: item.text,
        options: sectionOptions,
        answer: section,
        note: '${item.reference} is in $section.',
      ),
    );
    if (questions.length == sectionOptions.length) break;
  }
  return questions;
}
