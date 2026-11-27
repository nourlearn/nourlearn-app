import 'package:flutter/foundation.dart';

/// Who is using the app. Real roles come from Firebase custom claims and are
/// checked again by the security rules and Cloud Functions.
enum UserRole {
  student('طالب'),
  director('مدير المعهد'),
  teacher('أستاذ'),
  admin('إدارة'),

  /// Registers students and follows up their problems, nothing else
  /// (guide v1.13).
  employee('موظف');

  const UserRole(this.label);
  final String label;
}

enum SubmissionKind {
  lesson('درس'),
  question('سؤال'),
  announcement('إعلان');

  const SubmissionKind(this.label);
  final String label;
}

/// Teachers' content waits for the administration before students see it.
enum ReviewStatus {
  pending('بانتظار الموافقة'),
  approved('منشور'),
  rejected('مرفوض');

  const ReviewStatus(this.label);
  final String label;
}

enum Audience {
  all('كل الطلاب'),
  subject('طلاب مادة'),
  governorate('محافظة');

  const Audience(this.label);
  final String label;
}

@immutable
class LessonDraft {
  const LessonDraft({
    required this.unitId,
    required this.unitTitle,
    required this.title,
    required this.minutes,
    this.videoId,
    this.isFree = false,
    this.attachments = const [],
    this.publishAt,
  });

  final String unitId;
  final String unitTitle;
  final String title;
  final int minutes;

  /// Bunny Stream video id.
  final String? videoId;
  final bool isFree;

  /// File names (the files themselves go to Storage later).
  final List<String> attachments;

  /// Scheduled publishing; null means as soon as it is approved.
  final DateTime? publishAt;
}

@immutable
class QuestionDraft {
  const QuestionDraft({
    required this.unitId,
    required this.unitTitle,
    required this.text,
    required this.options,
    required this.correct,
    this.explanation,
    this.imageId,
  });

  final String unitId;
  final String unitTitle;
  final String text;
  final List<String> options;
  final int correct;
  final String? explanation;
  final String? imageId;
}

@immutable
class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.body,
    required this.audience,
    required this.authorName,
    required this.createdAt,
    this.target,
  });

  final String id;
  final String title;
  final String body;
  final Audience audience;

  /// Subject id for [Audience.subject], governorate for [Audience.governorate].
  final String? target;
  final String authorName;
  final DateTime createdAt;

  /// Whether a student with these details should see it.
  bool reaches({required String? governorate, required Set<String> subjectIds}) => switch (audience) {
        Audience.all => true,
        Audience.governorate => target == governorate,
        Audience.subject => target != null && subjectIds.contains(target),
      };
}

/// Something a teacher sent for review.
@immutable
class Submission {
  const Submission({
    required this.id,
    required this.kind,
    required this.subjectId,
    required this.authorName,
    required this.createdAt,
    this.status = ReviewStatus.pending,
    this.reviewNote,
    this.lesson,
    this.question,
    this.announcement,
  });

  final String id;
  final SubmissionKind kind;
  final String subjectId;
  final String authorName;
  final DateTime createdAt;
  final ReviewStatus status;
  final String? reviewNote;
  final LessonDraft? lesson;
  final QuestionDraft? question;
  final Announcement? announcement;

  String get title => switch (kind) {
        SubmissionKind.lesson => lesson!.title,
        SubmissionKind.question => question!.text,
        SubmissionKind.announcement => announcement!.title,
      };

  String get detail => switch (kind) {
        SubmissionKind.lesson =>
          '${lesson!.unitTitle} · ${lesson!.minutes} دقيقة${lesson!.isFree ? ' · مجاني' : ''}'
              '${lesson!.attachments.isEmpty ? '' : ' · ${lesson!.attachments.length} ملفات'}',
        SubmissionKind.question => '${question!.unitTitle} · الجواب: ${question!.options[question!.correct]}',
        SubmissionKind.announcement => announcement!.body,
      };

  Submission withId(String newId) => Submission(
        id: newId,
        kind: kind,
        subjectId: subjectId,
        authorName: authorName,
        createdAt: createdAt,
        status: status,
        reviewNote: reviewNote,
        lesson: lesson,
        question: question,
        announcement: announcement,
      );

  Submission reviewed(ReviewStatus newStatus, String? note) => Submission(
        id: id,
        kind: kind,
        subjectId: subjectId,
        authorName: authorName,
        createdAt: createdAt,
        status: newStatus,
        reviewNote: note,
        lesson: lesson,
        question: question,
        announcement: announcement,
      );
}

/// A tutor question the student sent on to the teacher.
@immutable
class ForwardedQuestion {
  const ForwardedQuestion({
    required this.id,
    required this.subjectId,
    required this.studentId,
    required this.studentName,
    required this.text,
    required this.askedAt,
    this.answer,
    this.answeredAt,
  });

  final String id;
  final String subjectId;
  final String studentId;
  final String studentName;
  final String text;
  final DateTime askedAt;
  final String? answer;
  final DateTime? answeredAt;

  bool get answered => answer != null;

  ForwardedQuestion answerWith(String text) => ForwardedQuestion(
        id: id,
        subjectId: subjectId,
        studentId: studentId,
        studentName: studentName,
        text: this.text,
        askedAt: askedAt,
        answer: text,
        answeredAt: DateTime.now(),
      );
}

@immutable
class TeacherStats {
  const TeacherStats({
    required this.subscribers,
    required this.lessonViews,
    required this.averageQuizPercent,
    required this.monthIncomeSyp,
    required this.sharePercent,
    required this.topQuestions,
  });

  final int subscribers;
  final int lessonViews;
  final int averageQuizPercent;
  final int monthIncomeSyp;

  /// The teacher's share of each subscription (set by the partners).
  final int sharePercent;
  final List<String> topQuestions;
}

/// The subject key a full subject id ends with: 'intensive-math' → 'math'.
String subjectKeyOf(String subjectId) => subjectId.substring(subjectId.indexOf('-') + 1);

String? validateLessonDraft({required String title, required String minutes}) {
  if (title.trim().length < 3) return 'اكتب عنوان الدرس';
  final m = int.tryParse(minutes.trim());
  if (m == null || m < 1 || m > 300) return 'مدة الفيديو بالدقايق، بين 1 و 300';
  return null;
}

String? validateQuestionDraft({required String text, required List<String> options, required int? correct}) {
  if (text.trim().length < 5) return 'اكتب نص السؤال';
  if (options.any((o) => o.trim().isEmpty)) return 'عبّي الخيارات الأربعة';
  if (options.map((o) => o.trim()).toSet().length != options.length) return 'في خيارين متشابهين';
  if (correct == null) return 'حدّد الجواب الصح';
  return null;
}
