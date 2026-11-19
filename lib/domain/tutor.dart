import 'package:flutter/foundation.dart';

@immutable
class TutorMessage {
  const TutorMessage({
    required this.id,
    required this.fromStudent,
    required this.text,
    required this.at,
    this.forwarded = false,
    this.note = false,
  });

  final String id;
  final bool fromStudent;
  final String text;
  final DateTime at;

  /// The student sent this question on to the teacher.
  final bool forwarded;

  /// A small system line in the thread (not a tutor answer).
  final bool note;

  TutorMessage markForwarded() =>
      TutorMessage(id: id, fromStudent: fromStudent, text: text, at: at, forwarded: true, note: note);
}

/// Free students get a few questions a day to try the tutor (guide section 7);
/// subscribers get their tier's daily limit.
const trialTutorQuestions = 3;

@immutable
class TutorState {
  const TutorState({this.threads = const {}, this.usedToday = 0, this.day});

  /// subjectId → messages, oldest first.
  final Map<String, List<TutorMessage>> threads;
  final int usedToday;
  final DateTime? day;

  List<TutorMessage> thread(String subjectId) => threads[subjectId] ?? const [];
}
