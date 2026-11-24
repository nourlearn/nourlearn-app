import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/exams/demo_exams.dart';
import '../data/exams/exam_repository.dart';
import '../data/firebase/firestore_assessment.dart';
import '../domain/exams.dart';
import 'session.dart';

/// Demo in memory; real builds override it with FirestoreExamRepository (main.dart).
final examRepositoryProvider = Provider<ExamRepository>((ref) => DemoExamRepository());

final quizzesForSubjectProvider = FutureProvider.family<List<Quiz>, String>(
  (ref, subjectId) => ref.watch(examRepositoryProvider).quizzesForSubject(subjectId),
);

final quizProvider = FutureProvider.family<Quiz?, String>(
  (ref, quizId) => ref.watch(examRepositoryProvider).quiz(quizId),
);

bool canOpenQuiz(Quiz quiz, {required bool subscribed}) => quiz.isFree || subscribed;

/// Real builds: the student's attempts and notification marker in Firestore.
/// Null in demo builds and tests (kept in memory).
final studentRecordsProvider = Provider<FirestoreStudentRecords?>((ref) => null);

/// Loads users/{uid}.app once for this user and hands it to [apply]
/// (real builds only; demo builds and tests keep everything in memory).
void loadStudentApp(Ref ref, void Function(Map<String, dynamic> app) apply) {
  final uid = ref.watch(sessionProvider.select((s) => s.user?.id));
  final records = ref.watch(studentRecordsProvider);
  if (uid == null || records == null) return;
  records.appState(uid).then(apply, onError: (Object _) {});
}

/// Saves one key of users/{uid}.app; failures are ignored (best effort).
void saveStudentApp(Ref ref, String key, Object value) {
  final uid = ref.read(sessionProvider).user?.id;
  if (uid == null) return;
  ref.read(studentRecordsProvider)?.saveApp(uid, key, value).catchError((Object _) {});
}

/// Finished attempts per quiz, kept per student in Firestore so a
/// comprehensive exam can't be taken twice, even after reinstalling.
class AttemptsController extends Notifier<Map<String, List<QuizAttempt>>> {
  @override
  Map<String, List<QuizAttempt>> build() {
    final uid = ref.watch(sessionProvider.select((s) => s.user?.id));
    final records = ref.watch(studentRecordsProvider);
    if (uid != null && records != null) {
      records.attempts(uid).then((list) {
        if (!ref.mounted) return;
        final byQuiz = <String, List<QuizAttempt>>{};
        for (final a in list) {
          (byQuiz[a.quizId] ??= []).add(a);
        }
        // Keep anything finished while loading.
        for (final e in state.entries) {
          final list = byQuiz[e.key] ??= [];
          final extra = e.value.where((a) => !list.any((b) => b.at == a.at)).toList();
          list.addAll(extra);
        }
        state = byQuiz;
      }, onError: (Object _) {});
    }
    return const {};
  }

  void add(QuizAttempt attempt) {
    state = {
      ...state,
      attempt.quizId: [...?state[attempt.quizId], attempt],
    };
    final uid = ref.read(sessionProvider).user?.id;
    if (uid != null) ref.read(studentRecordsProvider)?.addAttempt(uid, attempt).catchError((Object _) {});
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
