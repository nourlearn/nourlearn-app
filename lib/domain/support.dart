import 'package:flutter/foundation.dart';

/// Guide section 9: an in-app ticket goes to the administration.
enum TicketKind {
  general('سؤال عام'),
  profile('تعديل الاسم أو الرقم'),
  device('نقل الجهاز'),
  freeze('تجميد الاشتراك'),
  technical('مشكلة تقنية');

  const TicketKind(this.label);
  final String label;
}

@immutable
class SupportTicket {
  const SupportTicket({
    required this.id,
    required this.userId,
    required this.studentName,
    required this.kind,
    required this.message,
    required this.createdAt,
    this.reply,
    this.closed = false,
  });

  final String id;
  final String userId;
  final String studentName;
  final TicketKind kind;
  final String message;
  final DateTime createdAt;
  final String? reply;
  final bool closed;

  SupportTicket answered(String text) => SupportTicket(
        id: id,
        userId: userId,
        studentName: studentName,
        kind: kind,
        message: message,
        createdAt: createdAt,
        reply: text,
        closed: true,
      );
}

@immutable
class FaqEntry {
  const FaqEntry({required this.question, required this.answer, this.subjectTitle});

  final String question;
  final String answer;

  /// Set when a teacher published it from a forwarded question.
  final String? subjectTitle;
}
