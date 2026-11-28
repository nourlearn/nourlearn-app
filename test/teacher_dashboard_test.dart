import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/app/exams_state.dart';
import 'package:nourlearn/app/learning.dart';
import 'package:nourlearn/app/theme.dart';
import 'package:nourlearn/data/content/demo_content.dart';
import 'package:nourlearn/data/exams/demo_exams.dart';
import 'package:nourlearn/features/studio/studio_screen.dart';

Future<void> _pump(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        contentRepositoryProvider.overrideWithValue(DemoContentRepository(delay: Duration.zero)),
        examRepositoryProvider.overrideWithValue(DemoExamRepository(delay: Duration.zero)),
      ],
      child: MaterialApp(
        theme: buildNoorTheme(Brightness.dark),
        home: const Directionality(textDirection: TextDirection.rtl, child: StudioScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the teacher home: name, numbers, what is waiting, readiness (guide v1.13)', (tester) async {
    await _pump(tester, const Size(1300, 2600));
    expect(find.text('درساً في المادة'), findsOneWidget);
    expect(find.text('بحاجة إلى انتباهك'), findsOneWidget);
    expect(find.text('جاهزية المادة'), findsOneWidget);
    expect(find.text('المدرس الذكي'), findsOneWidget);
  });

  testWidgets('«الشروحات» opens inside the dashboard', (tester) async {
    await _pump(tester, const Size(1300, 2600));
    await tester.tap(find.text('الشروحات'));
    await tester.pumpAndSettle();
    expect(find.text('احفظ الشرح'), findsOneWidget);
  });

  testWidgets('phones: groups on the bottom bar, sections on top, back goes home', (tester) async {
    await _pump(tester, const Size(420, 1800));
    expect(find.text('درساً في المادة'), findsOneWidget);
    // The bottom bar.
    expect(find.text('الدروس'), findsOneWidget);
    expect(find.text('طلابي'), findsOneWidget);
    await tester.tap(find.text('المدرس الذكي'));
    await tester.pumpAndSettle();
    // The group's sections as a row of buttons.
    expect(find.widgetWithText(ChoiceChip, 'المعرفة'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'الشروحات'));
    await tester.pumpAndSettle();
    expect(find.text('احفظ الشرح'), findsOneWidget);
    // The phone's back button returns to the home page instead of leaving.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('درساً في المادة'), findsOneWidget);
  });

  testWidgets('lessons: track → section → unit, and the teacher deletes a section', (tester) async {
    await _pump(tester, const Size(1300, 2600));
    await tester.tap(find.text('دروس المنهاج'));
    await tester.pumpAndSettle();
    expect(find.text('التأسيس'), findsOneWidget);
    expect(find.text('المنهاج'), findsOneWidget);
    await tester.tap(find.text('المكثّفة'));
    await tester.pumpAndSettle();
    expect(find.text('التحليل'), findsOneWidget);
    expect(find.text('الجبر'), findsOneWidget);

    await tester.tap(find.text('التحليل'));
    await tester.pumpAndSettle();
    expect(find.text('التكامل'), findsOneWidget);
    await tester.tap(find.text('التكامل'));
    await tester.pumpAndSettle();
    expect(find.text('درس جديد'), findsOneWidget);
    expect(find.text('سؤال لاختبار الوحدة'), findsOneWidget);

    // Back one level at a time.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('الجبر'), findsOneWidget);

    // Delete «الجبر» (the second section).
    await tester.tap(find.byTooltip('خيارات').at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('حذف «الجبر»'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'حذف'));
    await tester.pumpAndSettle();
    expect(find.text('الجبر'), findsNothing);
    expect(find.text('التحليل'), findsOneWidget);
  });
}
