import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/exams/assessment_repository.dart';
import '../data/exams/demo_assessment.dart';
import '../domain/big_exam.dart';
import '../domain/exams.dart';
import '../domain/placement.dart';
import 'exams_state.dart';
import 'learning.dart';
import 'session.dart';

final assessmentRepositoryProvider = Provider<AssessmentRepository>((ref) => DemoAssessmentRepository());

final scheduledExamsProvider = FutureProvider<List<ScheduledExam>>(
  (ref) => ref.watch(assessmentRepositoryProvider).scheduled(),
);

final cutoffsProvider = FutureProvider<CutoffTable>((ref) => ref.watch(assessmentRepositoryProvider).cutoffs());

final placementBankProvider = FutureProvider<List<PlacementQuestion>>(
  (ref) => ref.watch(assessmentRepositoryProvider).placementBank(),
);

/// The next (or running) comprehensive exam of the track the student follows.
final nextExamProvider = Provider<ScheduledExam?>((ref) {
  final trackId = ref.watch(selectedTrackProvider);
  final exams = ref.watch(scheduledExamsProvider).value ?? const <ScheduledExam>[];
  final now = DateTime.now();
  for (final e in exams) {
    if (e.trackId == trackId && e.phase(now) != ExamPhase.closed) return e;
  }
  return null;
});

/// The tutor is locked while a comprehensive exam is running (guide section 7).
bool examRunning(WidgetRef ref) {
  final exams = ref.watch(scheduledExamsProvider).value ?? const <ScheduledExam>[];
  final now = DateTime.now();
  return exams.any((e) => e.phase(now) == ExamPhase.open);
}

@immutable
class BigExamPaper {
  const BigExamPaper({required this.exam, required this.quiz, required this.unitOf});

  final ScheduledExam exam;
  final Quiz quiz;

  /// question id → (unit id, unit title), for the weak points.
  final Map<String, (String, String)> unitOf;
}

/// Every unit question of the track's subjects, in this student's order.
final bigExamPaperProvider = FutureProvider.family<BigExamPaper?, String>((ref, examId) async {
  final exams = await ref.watch(scheduledExamsProvider.future);
  final matches = exams.where((e) => e.id == examId).toList();
  if (matches.isEmpty) return null;
  final exam = matches.first;
  final subjects = await ref.watch(subjectsProvider(exam.trackId).future);
  final repo = ref.watch(examRepositoryProvider);
  final unitTitles = {for (final s in subjects) for (final u in s.units) u.id: '${u.title} (${s.title})'};
  final questions = <Question>[];
  final unitOf = <String, (String, String)>{};
  for (final s in subjects) {
    for (final q in await repo.quizzesForSubject(s.id)) {
      if (q.kind != QuizKind.unit || q.unitId == null) continue;
      for (final question in q.questions) {
        questions.add(question);
        unitOf[question.id] = (q.unitId!, unitTitles[q.unitId!] ?? q.title);
      }
    }
  }
  final studentId = ref.watch(sessionProvider).user?.id ?? '';
  return BigExamPaper(
    exam: exam,
    unitOf: unitOf,
    quiz: Quiz(
      id: exam.id,
      subjectId: subjects.isEmpty ? '' : subjects.first.id,
      title: exam.title,
      kind: QuizKind.examModel,
      minutes: exam.minutes,
      questions: shuffledFor(questions, studentId),
    ),
  );
});

/// One subject's teacher-made placement questions (guide v1.13).
final placementOfProvider = FutureProvider.family<List<PlacementQuestion>, String>(
  (ref, subjectKey) => ref.watch(assessmentRepositoryProvider).placementOf(subjectKey),
);
