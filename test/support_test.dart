import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/app/assessment_state.dart';
import 'package:nourlearn/app/learning.dart';
import 'package:nourlearn/app/support_state.dart';
import 'package:nourlearn/app/theme.dart';
import 'package:nourlearn/data/content/demo_content.dart';
import 'package:nourlearn/data/exams/demo_assessment.dart';
import 'package:nourlearn/data/support/demo_support.dart';
import 'package:nourlearn/domain/support.dart';
import 'package:nourlearn/features/settings/settings_screens.dart';
import 'package:nourlearn/features/support/support_screens.dart';

Widget _host(Widget child, DemoSupportRepository support) => ProviderScope(
      overrides: [
        supportRepositoryProvider.overrideWithValue(support),
        contentRepositoryProvider.overrideWithValue(DemoContentRepository(delay: Duration.zero)),
        assessmentRepositoryProvider.overrideWithValue(DemoAssessmentRepository(delay: Duration.zero)),
      ],
      child: MaterialApp(
        theme: buildNoorTheme(Brightness.dark),
        home: Directionality(textDirection: TextDirection.rtl, child: child),
      ),
    );

void main() {
  test('tickets: open, list per student, reply closes; FAQ grows', () async {
    final repo = DemoSupportRepository(delay: Duration.zero);
    final t = await repo.open(userId: 'u', studentName: 'سارة', kind: TicketKind.freeze, message: 'مسافرة شهر');
    expect((await repo.tickets(userId: 'u')).single.closed, isFalse);
    expect((await repo.tickets()).length, 2);
    await repo.reply(t.id, 'تجمّد اشتراكك');
    expect((await repo.tickets(userId: 'u')).single.reply, 'تجمّد اشتراكك');
    final before = (await repo.faqs()).length;
    await repo.publishFaq(const FaqEntry(question: 'س', answer: 'ج', subjectTitle: 'الرياضيات'));
    expect((await repo.faqs()).length, before + 1);
    expect((await repo.faqs()).first.subjectTitle, 'الرياضيات');
  });

  test('downloads add up and can be removed', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final d = c.read(downloadsProvider.notifier);
    d.download('intensive-math-s0-u0-l0', 20);
    d.download('intensive-math-s0-u0-l1', 10);
    expect(c.read(downloadsProvider).values.fold<int>(0, (a, b) => a + b), 270);
    d.remove('intensive-math-s0-u0-l0');
    expect(c.read(downloadsProvider).keys, ['intensive-math-s0-u0-l1']);
    d.clear();
    expect(c.read(downloadsProvider), isEmpty);
  });

  testWidgets('a student sends a ticket and sees it in the list', (tester) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = DemoSupportRepository(delay: Duration.zero);
    await tester.pumpWidget(_host(const SupportScreen(kind: TicketKind.device), repo));
    await tester.pumpAndSettle();
    expect(find.text('ما بعتت طلبات.'), findsOneWidget);

    await tester.tap(find.text(SupportScreen.sendLabel));
    await tester.pumpAndSettle();
    expect(find.text('اكتب شو المشكلة بكم كلمة'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'غيّرت موبايلي');
    await tester.tap(find.text(SupportScreen.sendLabel));
    await tester.pumpAndSettle();
    expect(find.text('وصل طلبك للإدارة، وبيوصلك الرد هون'), findsOneWidget);
    // Nobody is signed in here, so read the ticket straight from the store.
    final all = (await tester.runAsync(repo.tickets))!;
    expect(all.first.message, 'غيّرت موبايلي');
    expect(all.first.kind, TicketKind.device);
  });

  testWidgets('the calculator averages the subjects and grades the reach', (tester) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_host(const CalculatorScreen(), DemoSupportRepository(delay: Duration.zero)));
    await tester.pumpAndSettle();
    expect(find.text('مجموعك المتوقع: 1,800'), findsOneWidget);
    expect(find.text('بتوصلها'), findsOneWidget);
    expect(find.text('بعيدة'), findsWidgets);
  });

  testWidgets('settings render the theme, notifications and the device', (tester) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_host(const SettingsScreen(), DemoSupportRepository(delay: Duration.zero)));
    await tester.pumpAndSettle();
    expect(find.text('الفاتح (الأساسي)'), findsOneWidget);
    expect(find.text('تذكير بالدراسة'), findsOneWidget);
    expect(find.text('هالجهاز'), findsOneWidget);
    await tester.tap(find.text('الليلي'));
    await tester.pumpAndSettle();
  });
}
