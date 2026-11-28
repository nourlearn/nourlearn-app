import 'package:flutter/foundation.dart';

/// Guide section 7: what the teacher feeds the smart tutor («عقل المدرس»).
enum BrainFileKind {
  pdf('PDF'),
  word('Word'),
  handwritten('صور بخط اليد'),
  ministry('دورات سابقة'),
  video('فيديو شرح'),
  style('ورقة الأسلوب'),
  voice('تسجيل صوتي');

  const BrainFileKind(this.label);
  final String label;
}

enum BrainFileStatus {
  processing('قيد التجهيز'),
  ready('جاهز'),
  problem('توجد مشكلة');

  const BrainFileStatus(this.label);
  final String label;
}

@immutable
class BrainFile {
  const BrainFile({
    required this.id,
    required this.subjectKey,
    required this.name,
    required this.kind,
    required this.addedAt,
    this.status = BrainFileStatus.processing,
    this.problem,
  });

  final String id;
  final String subjectKey;
  final String name;
  final BrainFileKind kind;
  final DateTime addedAt;
  final BrainFileStatus status;
  final String? problem;

  BrainFile withStatus(BrainFileStatus s) =>
      BrainFile(id: id, subjectKey: subjectKey, name: name, kind: kind, addedAt: addedAt, status: s, problem: problem);
}

/// The teacher's own words about how to explain, plus model answers.
@immutable
class TutorStyle {
  const TutorStyle({this.instructions = '', this.examples = const []});

  final String instructions;

  /// (question, the teacher's model answer).
  final List<(String, String)> examples;
}

/// An exercise the tutor generated from the teacher's files; the teacher
/// approves it before it joins the bank.
@immutable
class GeneratedExercise {
  const GeneratedExercise({
    required this.id,
    required this.subjectId,
    required this.unitId,
    required this.unitTitle,
    required this.text,
    required this.options,
    required this.correct,
    this.explanation,
  });

  final String id;
  final String subjectId;
  final String unitId;
  final String unitTitle;
  final String text;
  final List<String> options;
  final int correct;
  final String? explanation;
}

/// What a staff member may do in the admin dashboard.
enum Permission {
  payments('الدفعات'),
  content('المحتوى'),
  students('الطلاب والاشتراكات'),
  codes('الأكواد'),
  prices('الأسعار'),
  announcements('الإعلانات'),
  exams('الامتحانات'),
  support('الدعم'),
  reports('التقارير');

  const Permission(this.label);
  final String label;
}

enum StaffRole {
  admin('مدير'),
  employee('موظف'),
  teacher('أستاذ'),
  director('مدير المعهد');

  const StaffRole(this.label);
  final String label;

  Set<Permission> get defaults => switch (this) {
        StaffRole.admin => Permission.values.toSet(),
        StaffRole.employee => const {Permission.payments, Permission.support, Permission.students},
        StaffRole.teacher => const {},
        StaffRole.director => const {Permission.reports},
      };
}

@immutable
class StaffMember {
  const StaffMember({
    required this.id,
    required this.name,
    required this.contact,
    required this.role,
    required this.permissions,
    this.subjectKey,
  });

  final String id;
  final String name;

  /// Email or phone they sign in with.
  final String contact;
  final StaffRole role;
  final Set<Permission> permissions;

  /// For teachers: the subject they own.
  final String? subjectKey;

  StaffMember withPermissions(Set<Permission> p) =>
      StaffMember(id: id, name: name, contact: contact, role: role, permissions: p, subjectKey: subjectKey);
}

/// One line of the operations log (who did what, when).
@immutable
class AuditEntry {
  const AuditEntry({required this.at, required this.actor, required this.action, required this.detail});

  final DateTime at;
  final String actor;
  final String action;
  final String detail;
}
