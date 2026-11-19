import '../../domain/studio.dart';

/// Teacher submissions, the review queue, announcements and questions the
/// students forwarded from the smart tutor.
///
/// With Firebase: submissions are documents the teacher can create for their
/// own subject only; approving is a Cloud Function (admin role) that copies
/// the lesson or question into the published content.
abstract interface class StudioRepository {
  bool get isDemo;

  Future<List<Submission>> submissions({String? subjectId, ReviewStatus? status});
  Future<Submission> submit(Submission submission);
  Future<Submission> review(String submissionId, {required bool approve, String? note});

  /// Published announcements, newest first.
  Future<List<Announcement>> announcements();

  /// The administration publishes directly, without review.
  Future<Announcement> publishAnnouncement(Announcement announcement);

  Future<List<ForwardedQuestion>> forwarded({String? subjectKey, String? studentId});
  Future<ForwardedQuestion> forward({
    required String subjectId,
    required String studentId,
    required String studentName,
    required String text,
  });
  Future<void> answerForwarded(String questionId, String answer);

  Future<TeacherStats> stats(String subjectKey);
}
