import '../../domain/big_exam.dart';
import '../../domain/placement.dart';

/// Comprehensive exams, admission averages and the foundation placement bank.
abstract interface class AssessmentRepository {
  bool get isDemo;
  Future<List<ScheduledExam>> scheduled();
  Future<void> schedule(ScheduledExam exam);
  Future<void> cancel(String examId);
  Future<CutoffTable> cutoffs();
  Future<void> saveCutoffs(CutoffTable table);
  Future<List<PlacementQuestion>> placementBank();

  /// Teacher-made placement questions (guide v1.13), per subject.
  Future<List<PlacementQuestion>> placementOf(String subjectKey);
  Future<void> addPlacement(String subjectKey, PlacementQuestion q);
  Future<void> deletePlacement(String id);
}
