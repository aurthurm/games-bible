import 'daily_five.dart';
import 'local_round.dart';

/// The step named on the home trail card. A missing trail is the first step
/// of a new day, which is always Finish the Verse.
String trailStepName(DailyTrail? trail) {
  if (trail == null || trail.steps.isEmpty) return 'Step 1 of 5 · Finish the Verse';
  if (trail.completed || trail.current == null) return 'Finished for today';
  final step = trail.current!;
  return 'Step ${trail.index + 1} of ${trail.steps.length} · ${step.title}';
}

/// One line for a local round. The verse reference is named separately.
String localRoundRule(LocalKind kind) {
  return switch (kind) {
    LocalKind.choose => 'Choose the line this verse supports.',
    LocalKind.order => 'Put the events in the order the book tells them.',
    LocalKind.type => 'Type the missing word from the verse.',
    LocalKind.spell => 'Tap the letters back into the name.',
    LocalKind.grid => 'Find the name in the grid.',
    LocalKind.act => 'A person in the room judges. There is no timer.',
  };
}

class VerseMark {
  const VerseMark({required this.start, required this.end});

  final int start;
  final int end;

  String slice(String text) => text.substring(start, end);
}

/// The supporting span inside the supplied verse.
///
/// A pack span is used when it sits inside the verse. Otherwise the answer
/// is marked only when those words already occur in the verse.
VerseMark? supportingSpan({
  required String text,
  int? spanStart,
  int? spanEnd,
  String answer = '',
}) {
  if (spanStart != null &&
      spanEnd != null &&
      spanStart >= 0 &&
      spanEnd > spanStart &&
      spanEnd <= text.length) {
    return VerseMark(start: spanStart, end: spanEnd);
  }
  return _spanInVerse(text, answer);
}

VerseMark? _spanInVerse(String text, String answer) {
  final candidates = <String>[];
  final trimmed = answer.trim();
  if (trimmed.isNotEmpty) candidates.add(trimmed);
  final colon = trimmed.indexOf(':');
  if (colon >= 0 && colon + 1 < trimmed.length) {
    candidates.add(trimmed.substring(colon + 1).trim());
  }
  final words = trimmed.split(RegExp(r'\s+')).where((word) => word.length > 2).toList();
  for (var length = words.length; length >= 2; length--) {
    for (var start = 0; start + length <= words.length; start++) {
      candidates.add(words.sublist(start, start + length).join(' '));
    }
  }
  final haystack = text.toLowerCase();
  VerseMark? best;
  for (final candidate in candidates) {
    if (candidate.length < 3) continue;
    final at = haystack.indexOf(candidate.toLowerCase());
    if (at < 0) continue;
    final mark = VerseMark(start: at, end: at + candidate.length);
    if (best == null || mark.end - mark.start > best.end - best.start) best = mark;
  }
  return best;
}

enum StepMark { finished, current, locked }

/// Journey steps before the correct prefix are finished, the next is current,
/// and the rest are locked. A completed path is all finished.
List<StepMark> journeyMarks({required int count, required int correctPrefix}) {
  if (count <= 0) return const [];
  final prefix = correctPrefix.clamp(0, count);
  return [
    for (var index = 0; index < count; index++)
      if (index < prefix)
        StepMark.finished
      else if (prefix == count || index > prefix)
        StepMark.locked
      else
        StepMark.current,
  ];
}

int correctPrefixLength(List<String> expected, List<String> placed) {
  var count = 0;
  while (count < expected.length && count < placed.length && expected[count] == placed[count]) {
    count++;
  }
  return count;
}
