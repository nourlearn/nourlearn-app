import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/exams/demo_exams.dart';
import '../data/exams/exam_repository.dart';
import '../domain/exams.dart';

/// Swap for the Firestore implementation once the Firebase projects exist.
final examRepositoryProvider = Provider<ExamRepository>((ref) => DemoExamRepository());

final quizzesForSubjectProvider = FutureProvider.family<List<Quiz>, String>(
  (ref, subjectId) => ref.watch(examRepositoryProvider).quizzesForSubject(subjectId),
);

final quizProvider = FutureProvider.family<Quiz?, String>(
  (ref, quizId) => ref.watch(examRepositoryProvider).quiz(quizId),
);

bool canOpenQuiz(Quiz quiz, {required bool subscribed}) => quiz.isFree || subscribed;

/// Finished attempts per quiz (in memory now; per student in Firestore later).
class AttemptsController extends Notifier<Map<String, List<QuizAttempt>>> {
  @override
  Map<String, List<QuizAttempt>> build() => const {};

  void add(QuizAttempt attempt) {
    state = {
      ...state,
      attempt.quizId: [...?state[attempt.quizId], attempt],
    };
  }
}

final attemptsProvider = NotifierProvider<AttemptsController, Map<String, List<QuizAttempt>>>(AttemptsController.new);

extension BestAttempt on Map<String, List<QuizAttempt>> {
  QuizAttempt? bestFor(String quizId) {
    final list = this[quizId];
    if (list == null || list.isEmpty) return null;
    return list.reduce((a, b) => b.correctCount > a.correctCount ? b : a);
  }
}
