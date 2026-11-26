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
  testWidgets('the teacher home: numbers, what is waiting, readiness (guide v1.12)', (tester) async {
    await _pump(tester, const Size(1300, 2600));
    expect(find.text('درس بالمادة'), findsOneWidget);
    expect(find.text('بحاجة لانتباهك'), findsOneWidget);
    expect(find.text('جاهزية المادة'), findsOneWidget);
    expect(find.text('المدرس الذكي'), findsOneWidget);
  });

  testWidgets('«شروحاتي» opens inside the dashboard', (tester) async {
    await _pump(tester, const Size(1300, 2600));
    await tester.tap(find.text('شروحاتي'));
    await tester.pumpAndSettle();
    expect(find.text('احفظ الشرح'), findsOneWidget);
  });

  testWidgets('phones get the sections as a scrolling row', (tester) async {
    await _pump(tester, const Size(420, 1800));
    expect(find.byType(ChoiceChip), findsWidgets);
    expect(find.text('درس بالمادة'), findsOneWidget);
  });
}
