import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'exams.dart';

enum ExamPhase { upcoming, open, closed }

/// The comprehensive exam: same day and hour for every student, set by the
/// administration each time (guide section 6).
@immutable
class ScheduledExam {
  const ScheduledExam({
    required this.id,
    required this.title,
    required this.trackId,
    required this.startsAt,
    required this.minutes,
  });

  final String id;
  final String title;
  final String trackId;
  final DateTime startsAt;
  final int minutes;

  DateTime get endsAt => startsAt.add(Duration(minutes: minutes));

  ExamPhase phase(DateTime now) {
    if (now.isBefore(startsAt)) return ExamPhase.upcoming;
    if (now.isBefore(endsAt)) return ExamPhase.open;
    return ExamPhase.closed;
  }

  ScheduledExam copyWith({DateTime? startsAt}) =>
      ScheduledExam(id: id, title: title, trackId: trackId, startsAt: startsAt ?? this.startsAt, minutes: minutes);
}

/// Last year's admission average for a specialization (المفاضلة), entered by
/// the administration every year.
@immutable
class Cutoff {
  const Cutoff(this.specialization, this.percent);

  final String specialization;
  final double percent;
}

enum Reach {
  reachable('تصل إليها'),
  close('قريبة'),
  far('بعيدة');

  const Reach(this.label);
  final String label;
}

/// Within five points counts as close.
Reach reachFor(double myPercent, double cutoff) {
  if (myPercent >= cutoff) return Reach.reachable;
  return cutoff - myPercent <= 5 ? Reach.close : Reach.far;
}

/// The same questions in a different order for every student, stable for
/// one student (so a reload does not reshuffle).
List<T> shuffledFor<T>(List<T> items, String studentId) {
  final seed = studentId.codeUnits.fold<int>(17, (a, c) => (a * 31 + c) & 0x7fffffff);
  return [...items]..shuffle(math.Random(seed));
}

@immutable
class WeakPoint {
  const WeakPoint({required this.unitId, required this.unitTitle, required this.wrong, required this.total});

  final String unitId;
  final String unitTitle;
  final int wrong;
  final int total;
}

/// Units where the student got at least one question wrong, worst first.
List<WeakPoint> weakPoints(QuizAttempt attempt, Map<String, (String, String)> unitOfQuestion, List<Question> questions) {
  final wrong = <String, int>{};
  final total = <String, int>{};
  final titles = <String, String>{};
  for (final q in questions) {
    final unit = unitOfQuestion[q.id];
    if (unit == null) continue;
    final (unitId, unitTitle) = unit;
    titles[unitId] = unitTitle;
    total[unitId] = (total[unitId] ?? 0) + 1;
    if (attempt.answers[q.id] != q.correct) wrong[unitId] = (wrong[unitId] ?? 0) + 1;
  }
  final list = [
    for (final id in wrong.keys) WeakPoint(unitId: id, unitTitle: titles[id]!, wrong: wrong[id]!, total: total[id]!),
  ]..sort((a, b) => (b.wrong / b.total).compareTo(a.wrong / a.total));
  return list;
}
