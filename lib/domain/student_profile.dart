import 'package:flutter/foundation.dart';

/// What a student fills in once, right after the first sign-in (guide, chapter 12).
@immutable
class StudentProfile {
  const StudentProfile({
    required this.fullName,
    required this.phone,
    required this.governorate,
    required this.parentPhone,
    required this.targetSpecialization,
  });

  /// First, father's and family name.
  final String fullName;

  /// The student's own mobile, +9639XXXXXXXX (verified by SMS, or on the first
  /// payment for Google accounts).
  final String phone;
  final String governorate;

  /// +9639XXXXXXXX
  final String parentPhone;
  final String targetSpecialization;

  /// The first name, for greetings.
  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  static const governorates = [
    'دمشق',
    'ريف دمشق',
    'حلب',
    'حمص',
    'حماة',
    'اللاذقية',
    'طرطوس',
    'إدلب',
    'دير الزور',
    'الرقة',
    'الحسكة',
    'درعا',
    'السويداء',
    'القنيطرة',
  ];

  static const specializations = [
    'الطب البشري',
    'طب الأسنان',
    'الصيدلة',
    'الهندسة المعلوماتية',
    'الهندسة المدنية',
    'الهندسة المعمارية',
    'الهندسة الميكانيكية والكهربائية',
    'العلوم',
    'تخصص تاني',
    'لسا ما قررت',
  ];

  /// An Arabic error message, or null when the name has at least three parts.
  static String? validateFullName(String input) {
    final parts = input.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'اكتب اسمك الثلاثي';
    if (parts.length < 3) return 'اكتب الاسم الثلاثي: اسمك واسم أبوك والكنية';
    return null;
  }
}
