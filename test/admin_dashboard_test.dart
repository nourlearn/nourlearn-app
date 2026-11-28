import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/app/billing_state.dart';
import 'package:nourlearn/app/theme.dart';
import 'package:nourlearn/data/billing/demo_billing.dart';
import 'package:nourlearn/features/admin/admin_screen.dart';

Future<void> _pumpAdmin(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [billingRepositoryProvider.overrideWithValue(DemoBillingRepository(delay: Duration.zero))],
      child: MaterialApp(
        theme: buildNoorTheme(Brightness.dark),
        home: const Directionality(textDirection: TextDirection.rtl, child: AdminScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the overview shows the key numbers and what needs the admin (guide v1.10)', (tester) async {
    await _pumpAdmin(tester, const Size(1300, 2600));
    expect(find.text('طالب مسجّل'), findsOneWidget);
    expect(find.text('طالب جديد هذا الأسبوع'), findsOneWidget);
    expect(find.text('بحاجة إلى انتباهك'), findsOneWidget);
    expect(find.text('الدخل آخر ٦ أشهر'), findsOneWidget);
    expect(find.text('الطلاب حسب المحافظة'), findsOneWidget);
    // The side bar groups the sections.
    expect(find.text('المالية'), findsOneWidget);
    expect(find.text('التواصل'), findsOneWidget);
  });

  testWidgets('the students list: search and details', (tester) async {
    await _pumpAdmin(tester, const Size(1300, 2600));
    await tester.tap(find.text('الطلاب').last);
    await tester.pumpAndSettle();
    expect(find.text('عمر خالد الحلبي'), findsOneWidget);
    expect(find.text('راما محمد الأحمد'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'عمر');
    await tester.pumpAndSettle();
    expect(find.text('عمر خالد الحلبي'), findsOneWidget);
    expect(find.text('راما محمد الأحمد'), findsNothing);

    await tester.tap(find.text('عمر خالد الحلبي'));
    await tester.pumpAndSettle();
    expect(find.text('رقم ولي الأمر'), findsOneWidget);
  });

  testWidgets('phones: the logo and ☰ on top, five groups at the bottom (guide v1.13)', (tester) async {
    await _pumpAdmin(tester, const Size(420, 1800));
    expect(find.text('طالب مسجّل'), findsOneWidget);
    expect(find.text('لوحة الإدارة'), findsNothing);
    expect(find.text('منصة نون'), findsOneWidget);
    for (final g in ['الرئيسية', 'الطلاب', 'المالية', 'التعليم', 'التواصل']) {
      expect(find.text(g), findsWidgets);
    }
    await tester.tap(find.text('المالية'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ChoiceChip, 'الدفعات'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'الأكواد'), findsOneWidget);

    await tester.tap(find.byTooltip('القائمة'));
    await tester.pumpAndSettle();
    expect(find.text('الوضع الليلي'), findsOneWidget);
    expect(find.text('تسجيل الخروج'), findsOneWidget);
  });
}
