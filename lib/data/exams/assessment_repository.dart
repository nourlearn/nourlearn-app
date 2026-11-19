import '../../domain/big_exam.dart';
import '../../domain/placement.dart';

/// Comprehensive exams, admission averages and the foundation placement bank.
abstract interface class AssessmentRepository {
  bool get isDemo;
  Future<List<ScheduledExam>> scheduled();
  Future<void> schedule(ScheduledExam exam);
  Future<void> cancel(String examId);
  Future<List<Cutoff>> cutoffs();
  Future<void> saveCutoffs(List<Cutoff> cutoffs);
  Future<List<PlacementQuestion>> placementBank();
}
