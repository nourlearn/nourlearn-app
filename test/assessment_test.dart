import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/app/assessment_state.dart';
import 'package:nourlearn/app/exams_state.dart';
import 'package:nourlearn/app/learning.dart';
import 'package:nourlearn/app/theme.dart';
import 'package:nourlearn/data/content/demo_content.dart';
import 'package:nourlearn/data/exams/demo_assessment.dart';
import 'package:nourlearn/data/exams/demo_exams.dart';
import 'package:nourlearn/domain/big_exam.dart';
import 'package:nourlearn/domain/exams.dart';
import 'package:nourlearn/domain/placement.dart';
import 'package:nourlearn/features/exams/big_exam_screen.dart';

void main() {
  test('reach: at or above the cutoff, within five points, or far', () {
    expect(reachFor(2160, 2160, 2400), Reach.reachable);
    expect(reachFor(2140, 2160, 2400), Reach.close);
    expect(reachFor(2100, 2160, 2400), Reach.far);
    expect(totalLabel(2184), '2,184');
  });

  test('every student gets the same questions in their own stable order', () {
    final items = List.generate(20, (i) => i);
    final a = shuffledFor(items, 'student-a');
    expect(shuffledFor(items, 'student-a'), a);
    expect(a.toSet(), items.toSet());
    expect(shuffledFor(items, 'student-b'), isNot(a));
  });

  test('weak points list the units with mistakes, worst first', () {
    const qs = [
      Question(id: 'q1', text: '', options: ['a', 'b'], correct: 0),
      Question(id: 'q2', text: '', options: ['a', 'b'], correct: 0),
      Question(id: 'q3', text: '', options: ['a', 'b'], correct: 0),
    ];
    final attempt = QuizAttempt(quizId: 'x', answers: const {'q1': 1, 'q2': 0, 'q3': 1}, correctCount: 1, total: 3, seconds: 1, at: DateTime(2027));
    final weak = weakPoints(attempt, const {'q1': ('u1', 'الأولى'), 'q2': ('u1', 'الأولى'), 'q3': ('u2', 'التانية')}, qs);
    expect(weak.map((w) => w.unitId), ['u2', 'u1']);
    expect(weak.last.wrong, 1);
  });

  group('placement', () {
    late List<PlacementQuestion> bank;
    setUp(() async => bank = await DemoAssessmentRepository(delay: Duration.zero).placementBank());

    test('answer keys are right after shuffling', () {
      const right = {
        '1/2 + 1/4 = ؟': '3/4',
        '(2/3) ÷ (4/9) = ؟': '3/2',
        '1 ÷ (1 + 1/2) = ؟': '2/3',
        '2³ = ؟': '8',
        '√(16 × 9) = ؟': '12',
        '2⁵ × 2⁻² = ؟': '8',
      };
      for (final q in bank.where((q) => right.containsKey(q.text))) {
        expect(q.options[q.correct], right[q.text], reason: q.text);
      }
      expect(bank.map((q) => q.correct).toSet().length, 4);
    });

    test('all right: strong everywhere, eight questions, hard ones asked', () {
      final s = PlacementSession(bank);
      while (!s.done) {
        s.answer(s.current.correct);
      }
      expect(s.answered.length, s.length);
      expect(s.answered.where((a) => a.$1.level == 3).length, 4);
      expect(s.results.values.toSet(), {TopicLevel.strong});
      expect(s.overall, startsWith('متقدّم'));
    });

    test('all wrong: easy questions next, weak everywhere', () {
      final s = PlacementSession(bank);
      while (!s.done) {
        s.answer(-1);
      }
      expect(s.answered.where((a) => a.$1.level == 1).length, 4);
      expect(s.results.values.toSet(), {TopicLevel.weak});
      expect(s.overall, startsWith('مبتدئ'));
    });
  });

  testWidgets('leaving the running exam submits it and shows specializations and weak points', (tester) async {
    tester.view.physicalSize = const Size(1200, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final assessment = DemoAssessmentRepository(delay: Duration.zero);
    await tester.runAsync(() async {
      final exam = (await assessment.scheduled()).firstWhere((e) => e.trackId == 'intensive');
      await assessment.schedule(exam.copyWith(startsAt: DateTime.now().subtract(const Duration(minutes: 1))));
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          contentRepositoryProvider.overrideWithValue(DemoContentRepository(delay: Duration.zero)),
          examRepositoryProvider.overrideWithValue(DemoExamRepository(delay: Duration.zero)),
          assessmentRepositoryProvider.overrideWithValue(assessment),
        ],
        child: MaterialApp(
          theme: buildNoorTheme(Brightness.dark),
          home: const Directionality(textDirection: TextDirection.rtl, child: BigExamRunScreen(examId: 'big-intensive-1')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('من 19'), findsOneWidget);

    await tester.tap(find.byTooltip('إغلاق'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('اطلع'));
    await tester.pumpAndSettle();
    expect(find.text('نتيجة الامتحان الشامل'), findsOneWidget);
    expect(find.text('مجموعك المتوقع: 0 من 2,400'), findsOneWidget);
    expect(find.text('بعيدة'), findsWidgets);
    expect(find.text('نقاط الضعف'), findsOneWidget);
    expect(find.text('راجعها مع المدرس'), findsWidgets);
  });
}
