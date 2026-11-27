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

/// Last year's admission total for a specialization (المفاضلة), entered by
/// the administration every year (guide v1.13: by total, not percent).
@immutable
class Cutoff {
  const Cutoff(this.specialization, this.total);

  final String specialization;
  final double total;
}

/// The admission table: the full mark the administration sets (2400…) and
/// each specialization's total.
@immutable
class CutoffTable {
  const CutoffTable({required this.maxTotal, required this.items});

  static const defaultMaxTotal = 2400.0;

  final double maxTotal;
  final List<Cutoff> items;

  /// A score in percent (a quiz, the comprehensive exam) as a total.
  double totalOf(double percent) => percent * maxTotal / 100;

  Reach reach(double myTotal, double cutoff) => reachFor(myTotal, cutoff, maxTotal);
}

enum Reach {
  reachable('بتوصلها'),
  close('قريبة'),
  far('بعيدة');

  const Reach(this.label);
  final String label;
}

/// Within 1% of the full mark counts as close (24 marks out of 2400).
Reach reachFor(double myTotal, double cutoff, double maxTotal) {
  if (myTotal >= cutoff) return Reach.reachable;
  return cutoff - myTotal <= maxTotal * 0.01 ? Reach.close : Reach.far;
}

/// «2,184» style for totals.
String totalLabel(double v) {
  final s = v.round().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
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
