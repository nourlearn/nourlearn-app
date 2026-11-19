import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/app/billing_state.dart';
import 'package:nourlearn/app/exams_state.dart';
import 'package:nourlearn/app/learning.dart';
import 'package:nourlearn/app/router.dart';
import 'package:nourlearn/app/theme.dart';
import 'package:nourlearn/data/billing/demo_billing.dart';
import 'package:nourlearn/data/content/demo_content.dart';
import 'package:nourlearn/data/exams/demo_exams.dart';
import 'package:nourlearn/data/studio/demo_studio.dart';
import 'package:nourlearn/domain/studio.dart';
import 'package:nourlearn/features/admin/admin_screen.dart';

void main() {
  late DemoContentRepository content;
  late DemoExamRepository exams;
  late DemoStudioRepository studio;

  setUp(() {
    content = DemoContentRepository(delay: Duration.zero);
    exams = DemoExamRepository(delay: Duration.zero);
    studio = DemoStudioRepository(
      delay: Duration.zero,
      publishLesson: content.addLesson,
      publishQuestion: exams.addQuestion,
    );
  });

  Submission lesson({DateTime? publishAt}) => Submission(
        id: '',
        kind: SubmissionKind.lesson,
        subjectId: 'intensive-physics',
        authorName: 'أستاذ',
        createdAt: DateTime.now(),
        lesson: LessonDraft(
          unitId: 'intensive-physics-s0-u1',
          unitTitle: 'الوحدة الثانية',
          title: 'درس جديد من الأستاذ',
          minutes: 20,
          attachments: const ['ملخص.pdf'],
          publishAt: publishAt,
        ),
      );

  test('an approved lesson appears in its unit; a rejected one does not', () async {
    final a = await studio.submit(lesson());
    final b = await studio.submit(lesson());
    await studio.review(a.id, approve: true);
    await studio.review(b.id, approve: false, note: 'مكرر');
    final subject = (await content.subject('intensive-physics'))!;
    final unit = subject.units.firstWhere((u) => u.id == 'intensive-physics-s0-u1');
    expect(unit.lessons.where((l) => l.title == 'درس جديد من الأستاذ').length, 1);
    expect(unit.lessons.last.attachments.single.title, 'ملخص.pdf');
    final reviewed = await studio.submissions(subjectId: 'intensive-physics');
    expect(reviewed.firstWhere((s) => s.id == b.id).reviewNote, 'مكرر');
    expect(() => studio.review(a.id, approve: true), throwsStateError);
  });

  test('a scheduled lesson stays hidden until its date', () async {
    final s = await studio.submit(lesson(publishAt: DateTime.now().add(const Duration(days: 2))));
    await studio.review(s.id, approve: true);
    final subject = (await content.subject('intensive-physics'))!;
    expect(subject.lessons.where((l) => l.title == 'درس جديد من الأستاذ'), isEmpty);
  });

  test('an approved question creates a quiz for a subject that had none', () async {
    expect(await exams.quizzesForSubject('full-biology'), isEmpty);
    final s = await studio.submit(
      Submission(
        id: '',
        kind: SubmissionKind.question,
        subjectId: 'full-biology',
        authorName: 'أستاذ',
        createdAt: DateTime.now(),
        question: const QuestionDraft(
          unitId: 'full-biology-s1-u0',
          unitTitle: 'الوحدة الثالثة',
          text: 'سؤال تجريبي؟',
          options: ['أ', 'ب', 'ج', 'د'],
          correct: 2,
        ),
      ),
    );
    await studio.review(s.id, approve: true);
    final quizzes = await exams.quizzesForSubject('full-biology');
    expect(quizzes.first.id, 'full-biology-quiz-10');
    expect(quizzes.first.title, 'اختبار: الوحدة الثالثة');
    expect(quizzes.first.questions.single.correct, 2);
    expect((await exams.quiz('full-biology-quiz-10'))!.questions.length, 1);
    // Mathematics keeps its bank and gains the new question at the end.
    expect((await exams.quizzesForSubject('intensive-math')).length, 9);
  });

  test('announcements reach the right students', () {
    final a = Announcement(
      id: 'a',
      title: 't',
      body: 'b',
      audience: Audience.governorate,
      target: 'حلب',
      authorName: 'x',
      createdAt: DateTime.now(),
    );
    expect(a.reaches(governorate: 'حلب', subjectIds: const {}), isTrue);
    expect(a.reaches(governorate: 'حمص', subjectIds: const {}), isFalse);
  });

  test('forwarded questions can be answered', () async {
    final q = await studio.forward(subjectId: 'intensive-math', studentId: 'me', studentName: 'سارة', text: 'سؤال؟');
    await studio.answerForwarded(q.id, 'جواب');
    final mine = await studio.forwarded(studentId: 'me');
    expect(mine.single.answer, 'جواب');
    expect((await studio.forwarded(subjectKey: 'math')).length, 3);
  });

  test('validation and role guard', () {
    expect(validateLessonDraft(title: 'درس', minutes: '0'), isNotNull);
    expect(validateLessonDraft(title: 'درس', minutes: '25'), isNull);
    expect(validateQuestionDraft(text: 'سؤال طويل', options: ['1', '1', '2', '3'], correct: 0), isNotNull);
    expect(validateQuestionDraft(text: 'سؤال طويل', options: ['1', '2', '3', '4'], correct: null), isNotNull);
    expect(validateQuestionDraft(text: 'سؤال طويل', options: ['1', '2', '3', '4'], correct: 3), isNull);
    expect(roleGuard(UserRole.student, '/admin'), '/');
    expect(roleGuard(UserRole.teacher, '/admin'), '/');
    expect(roleGuard(UserRole.student, '/studio'), '/');
    expect(roleGuard(UserRole.teacher, '/studio'), isNull);
    expect(roleGuard(UserRole.admin, '/studio/lesson/x'), isNull);
    expect(subjectKeyOf('intensive-math'), 'math');
  });

  testWidgets('the admin approves a payment and publishes a lesson', (tester) async {
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          contentRepositoryProvider.overrideWithValue(content),
          examRepositoryProvider.overrideWithValue(exams),
          billingRepositoryProvider.overrideWithValue(DemoBillingRepository(delay: Duration.zero)),
        ],
        child: MaterialApp(
          theme: buildNoorTheme(Brightness.dark),
          home: const Directionality(textDirection: TextDirection.rtl, child: AdminScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('طلب دفع بانتظارك'), findsOneWidget);

    await tester.tap(find.text('الدفعات'));
    await tester.pumpAndSettle();
    expect(find.text(AdminScreen.approveLabel), findsNWidgets(2));
    await tester.tap(find.text(AdminScreen.approveLabel).first);
    await tester.pumpAndSettle();
    expect(find.text(AdminScreen.approveLabel), findsOneWidget);

    await tester.tap(find.text('المحتوى'));
    await tester.pumpAndSettle();
    expect(find.text('مراجعة سريعة قبل الاختبار'), findsOneWidget);
    // Newest first: the announcement, then the lesson.
    await tester.tap(find.text(AdminScreen.publishLabel).last);
    await tester.pumpAndSettle();
    expect(find.text('مراجعة سريعة قبل الاختبار'), findsNothing);
    // Repository futures need real async inside a widget test.
    final physics = (await tester.runAsync(() => content.subject('intensive-physics')))!;
    expect(physics.lessons.any((l) => l.title == 'مراجعة سريعة قبل الاختبار'), isTrue);
  });
}
