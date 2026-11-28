import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/app/billing_state.dart';
import 'package:nourlearn/app/exams_state.dart';
import 'package:nourlearn/app/learning.dart';
import 'package:nourlearn/app/notices_state.dart';
import 'package:nourlearn/app/session.dart';
import 'package:nourlearn/app/studio_state.dart';
import 'package:nourlearn/app/theme.dart';
import 'package:nourlearn/app/tutor_state.dart';
import 'package:nourlearn/core/arabic_text.dart';
import 'package:nourlearn/data/auth/demo_auth.dart';
import 'package:nourlearn/data/billing/demo_billing.dart';
import 'package:nourlearn/data/content/demo_content.dart';
import 'package:nourlearn/data/exams/demo_exams.dart';
import 'package:nourlearn/data/tutor/demo_tutor.dart';
import 'package:nourlearn/features/search/search_screen.dart';
import 'package:nourlearn/features/tutor/tutor_view.dart';

List<Override> _overrides() => [
      authRepositoryProvider.overrideWithValue(DemoAuthRepository(delay: Duration.zero)),
      contentRepositoryProvider.overrideWithValue(DemoContentRepository(delay: Duration.zero)),
      examRepositoryProvider.overrideWithValue(DemoExamRepository(delay: Duration.zero)),
      billingRepositoryProvider.overrideWithValue(DemoBillingRepository(delay: Duration.zero)),
      tutorRepositoryProvider.overrideWithValue(DemoTutorRepository(delay: Duration.zero)),
    ];

Widget _host(Widget child) => ProviderScope(
      overrides: _overrides(),
      child: MaterialApp(
        theme: buildNoorTheme(Brightness.dark),
        home: Directionality(textDirection: TextDirection.rtl, child: Scaffold(body: child)),
      ),
    );

void main() {
  test('Arabic search ignores hamza forms, taa marbuta and diacritics', () {
    expect(normalizeArabic('الإشتِقاق'), normalizeArabic('الاشتقاق'));
    expect(matchesQuery('الاشتقاق وتطبيقاته: الجزء الأول', 'اشتقاق الأول'), isTrue);
    expect(matchesQuery('التكامل', 'اشتقاق'), isFalse);
    expect(matchesQuery('نوطة الدرس', 'نوطه'), isTrue);
    expect(matchesQuery('الدرس ٣', 'الدرس 3'), isTrue);
    expect(subjectIdOfLesson('intensive-math-s0-u1-l2'), 'intensive-math');
  });

  test('the demo tutor answers math topics and says it is a sample', () async {
    final tutor = DemoTutorRepository(delay: Duration.zero);
    final a = await tutor.ask(subjectId: 'intensive-math', question: 'ما فهمت النِّهايات');
    expect(a, contains('0/0'));
    expect(a, contains('رد تجريبي'));
    final b = await tutor.ask(subjectId: 'intensive-physics', question: 'شو هو الاشتقاق؟');
    expect(b, contains('حوّل السؤال إلى الأستاذ'));
  });

  test('free students get three tutor questions a day', () async {
    final c = ProviderContainer(overrides: _overrides());
    addTearDown(c.dispose);
    final tutor = c.read(tutorProvider.notifier);
    for (var i = 0; i < trialTutorQuestionsForTest; i++) {
      await tutor.ask('intensive-math', 'سؤال $i');
    }
    expect(c.read(tutorProvider).thread('intensive-math').length, 6);
    await expectLater(tutor.ask('intensive-math', 'كمان'), throwsA(isA<TutorLimitReached>()));
  });

  test('notifications: welcome announcement, then the teacher answer', () async {
    final c = ProviderContainer(overrides: _overrides());
    addTearDown(c.dispose);
    await c.read(sessionProvider.notifier).signInWithGoogle();
    var notices = await c.read(noticesProvider.future);
    expect(notices.map((n) => n.title), contains('أهلاً بمنصة نون'));

    final userId = c.read(sessionProvider).user!.id;
    final studio = c.read(studioRepositoryProvider);
    final q = await studio.forward(subjectId: 'intensive-math', studentId: userId, studentName: 'سارة', text: 'سؤال؟');
    await studio.answerForwarded(q.id, 'هاد الجواب');
    c.invalidate(myForwardedProvider);
    notices = await c.read(noticesProvider.future);
    expect(notices.first.title, 'أجابك الأستاذ');
    expect(c.read(unreadNoticesProvider), 2);
    c.read(noticesSeenProvider.notifier).markAll();
    expect(c.read(unreadNoticesProvider), 0);
  });

  testWidgets('ask the tutor, then forward the question to the teacher', (tester) async {
    await tester.pumpWidget(_host(const TutorView(initialSubjectId: 'intensive-math')));
    await tester.pumpAndSettle();
    expect(find.text('متبقٍّ 3 من 3 أسئلة اليوم'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'اشرحلي النهايات');
    await tester.tap(find.byTooltip(TutorView.sendTooltip));
    await tester.pumpAndSettle();
    expect(find.textContaining('0/0'), findsOneWidget);
    expect(find.text('متبقٍّ 2 من 3 أسئلة اليوم'), findsOneWidget);

    await tester.tap(find.text(TutorView.forwardLabel));
    await tester.pumpAndSettle();
    expect(find.text('وصل سؤالك إلى الأستاذ. ستصلك إجابته في الإشعارات.'), findsOneWidget);
    expect(find.text(TutorView.forwardLabel), findsNothing);
  });

  testWidgets('search finds lessons and files', (tester) async {
    await tester.pumpWidget(_host(const SearchScreen()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'الإشتقاق');
    await tester.pumpAndSettle();
    expect(find.text('الاشتقاق وتطبيقاته: الجزء الأول'), findsOneWidget);
    expect(find.textContaining('الملفات'), findsOneWidget);
  });
}

const trialTutorQuestionsForTest = 3;
