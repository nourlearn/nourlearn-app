import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/data/firebase/firestore_assessment.dart';
import 'package:nourlearn/domain/big_exam.dart';
import 'package:nourlearn/domain/exams.dart';

void main() {
  test('comprehensive exam: round trip with a timestamp start', () {
    final e = ScheduledExam(id: 'big-full-1', title: 'الشامل ١', trackId: 'full', startsAt: DateTime(2026, 12, 5, 18), minutes: 90);
    final back = examFromMap(e.id, examToMap(e));
    expect(back.startsAt, e.startsAt);
    expect(back.endsAt, DateTime(2026, 12, 5, 19, 30));
    expect(back.trackId, 'full');
  });

  test('cutoffs: round trip, bad rows skipped', () {
    final m = cutoffsToMap(const CutoffTable(maxTotal: 2400, items: [Cutoff('الطب البشري', 2292), Cutoff('العلوم', 1488)]));
    final back = cutoffsFromMap(m).items;
    expect(back.map((c) => c.specialization), ['الطب البشري', 'العلوم']);
    expect(back.first.total, 2292);
    expect(cutoffsFromMap({'items': [{'percent': 3}]}).items, isEmpty);
    // Old documents in percent become totals (guide v1.13).
    expect(cutoffsFromMap({'items': [{'name': 'العلوم', 'percent': 50}]}).items.single.total, 1200);
    expect(cutoffsFromMap({'maxTotal': 2600, 'items': []}).maxTotal, 2600);
  });

  test('attempt: only the keys the rules allow, round trip', () {
    final a = QuizAttempt(quizId: 'big-full-1', answers: const {'q1': 2, 'q2': 0}, correctCount: 1, total: 2, seconds: 300, at: DateTime(2026, 12, 5, 18, 20));
    final m = attemptToMap(a, 'u1');
    expect({'uid', 'quizId', 'answers', 'correctCount', 'total', 'seconds', 'at'}.containsAll(m.keys), isTrue);
    final back = attemptFromMap(m);
    expect(back.answers, {'q1': 2, 'q2': 0});
    expect(back.percent, 50);
    expect(back.at, a.at);
  });
}
