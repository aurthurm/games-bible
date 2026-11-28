import 'local_round.dart';

class AskQuestion {
  const AskQuestion({required this.id, required this.text, required this.answer, required this.reply});

  final String id;
  final String text;

  /// `yes`, `no` or `unknown`.
  final String answer;
  final String reply;
}

/// Ask Twenty Questions: a bounded menu of questions about a hidden person or object.
class AskPlan {
  const AskPlan({required this.limit, required this.questions});

  final int limit;
  final List<AskQuestion> questions;

  AskQuestion? question(String id) {
    for (final question in questions) {
      if (question.id == id) return question;
    }
    return null;
  }
}

AskPlan? askPlanOf(LocalItem item) {
  final raw = item.raw['ask'];
  if (raw is! Map) return null;
  return AskPlan(
    limit: raw['limit'] as int? ?? 6,
    questions: [
      for (final entry in raw['questions'] as List<Object?>? ?? const [])
        if (entry is Map)
          AskQuestion(
            id: entry['id'] as String,
            text: entry['text'] as String,
            answer: entry['answer'] as String,
            reply: entry['reply'] as String? ?? '',
          ),
    ],
  );
}

class InterviewQuestion {
  const InterviewQuestion({required this.id, required this.text, required this.reply, required this.reference});

  final String id;
  final String text;

  /// A line of the supplied verse, word for word.
  final String reply;
  final String reference;
}

/// Witness Interview: a fictional witness whose only answers are lines of the verse.
class InterviewPlan {
  const InterviewPlan({required this.witness, required this.intro, required this.limit, required this.questions});

  final String witness;
  final String intro;
  final int limit;
  final List<InterviewQuestion> questions;

  InterviewQuestion? question(String id) {
    for (final question in questions) {
      if (question.id == id) return question;
    }
    return null;
  }
}

InterviewPlan? interviewPlanOf(LocalItem item) {
  final interview = item.raw['interview'];
  final witness = item.raw['witness'];
  if (interview is! Map || witness is! Map) return null;
  return InterviewPlan(
    witness: witness['name'] as String? ?? 'A fictional witness',
    intro: witness['intro'] as String? ?? '',
    limit: interview['limit'] as int? ?? 3,
    questions: [
      for (final entry in interview['questions'] as List<Object?>? ?? const [])
        if (entry is Map)
          InterviewQuestion(
            id: entry['id'] as String,
            text: entry['text'] as String,
            reply: entry['reply'] as String,
            reference: (entry['evidence'] as Map?)?['reference'] as String? ?? '',
          ),
    ],
  );
}

/// Layered hints for a riddle, easiest clue last to reveal.
List<String> hintsOf(LocalItem item) {
  final raw = item.raw['hints'];
  if (raw is! List) return const [];
  return [for (final hint in raw) hint as String];
}
