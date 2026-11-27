import 'package:flutter/foundation.dart';

enum QuizKind {
  /// A short quiz at the end of a unit.
  unit,

  /// A full exam model in the style of the baccalaureate.
  examModel,
}

@immutable
class Quiz {
  const Quiz({
    required this.id,
    required this.subjectId,
    required this.title,
    required this.kind,
    required this.minutes,
    required this.questions,
    this.unitId,
    this.isFree = false,
  });

  final String id;
  final String subjectId;
  final String? unitId;
  final String title;
  final QuizKind kind;

  /// Time limit; the quiz submits itself when it runs out.
  final int minutes;
  final List<Question> questions;

  /// Open without a subscription.
  final bool isFree;
}

/// Multiple choice. Typed and photographed answers come with the smart tutor
/// (guide, phase 4).
@immutable
class Question {
  const Question({required this.id, required this.text, required this.options, required this.correct, this.explanation, this.imageId});

  final String id;
  final String text;
  final List<String> options;

  /// Index of the right option. On the real backend the key stays on the
  /// server and grading happens there (guide, phase 2: protected answer keys).
  final int correct;
  final String? explanation;

  /// A picture for the question (guide v1.13): images/{imageId}.
  final String? imageId;
}

/// One finished try.
@immutable
class QuizAttempt {
  const QuizAttempt({required this.quizId, required this.answers, required this.correctCount, required this.total, required this.seconds, required this.at});

  final String quizId;

  /// questionId → chosen option (missing = not answered).
  final Map<String, int> answers;
  final int correctCount;
  final int total;
  final int seconds;
  final DateTime at;

  double get ratio => total == 0 ? 0 : correctCount / total;
  int get percent => (ratio * 100).round();
}

/// Grades a set of answers against the quiz.
QuizAttempt grade(Quiz quiz, Map<String, int> answers, {required int seconds, DateTime? at}) {
  var correct = 0;
  for (final q in quiz.questions) {
    if (answers[q.id] == q.correct) correct++;
  }
  return QuizAttempt(
    quizId: quiz.id,
    answers: Map.unmodifiable(answers),
    correctCount: correct,
    total: quiz.questions.length,
    seconds: seconds,
    at: at ?? DateTime.now(),
  );
}
