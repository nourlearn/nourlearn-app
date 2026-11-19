import '../../domain/exams.dart';

/// The question bank (Firestore later; answer keys stay on the server).
abstract interface class ExamRepository {
  Future<List<Quiz>> quizzesForSubject(String subjectId);
  Future<Quiz?> quiz(String quizId);
}
