import 'finish_the_verse.dart';

/// A saved clue is a draft. It is not published and it scores no XP.
class ClueDraft {
  const ClueDraft({required this.target, required this.clue, required this.reference});

  final String target;
  final String clue;
  final String reference;
}

const clueTargets = <String, List<String>>{
  'Ruth': ['Ruth'],
  'Jonah': ['Jonah'],
  'Joseph': ['Joseph'],
};

const clueEvidence = <String, String>{
  'Ruth': 'Ruth 1:16',
  'Jonah': 'Jonah 1:17',
  'Joseph': 'Genesis 37:28',
};

String? clueDraftProblem({required String clue, required String target}) {
  final names = clueTargets[target];
  if (names == null) return 'Choose Ruth, Jonah, or Joseph.';
  final text = clue.trim();
  if (text.length < 12) return 'Write a clue of at least a few words.';
  final folded = normalizePractice(text);
  for (final name in names) {
    if (RegExp('(?:^| )${normalizePractice(name)}(?: |\$)').hasMatch(folded)) {
      return 'The clue contains the answer, so it stays a draft and is not saved.';
    }
  }
  return null;
}
