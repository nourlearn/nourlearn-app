import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/app/billing_state.dart';
import 'package:nourlearn/app/studio_state.dart';
import 'package:nourlearn/app/theme.dart';
import 'package:nourlearn/data/billing/demo_billing.dart';
import 'package:nourlearn/domain/studio.dart';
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
    expect(find.text('طالب جديد هالأسبوع'), findsOneWidget);
    expect(find.text('بحاجة لانتباهك'), findsOneWidget);
    expect(find.text('الدخل آخر ٦ أشهر'), findsOneWidget);
    expect(find.text('الطلاب حسب المحافظة'), findsOneWidget);
    // The side bar groups the sections.
    expect(find.text('الطلاب والمال'), findsOneWidget);
  });

  testWidgets('the students list: search and details', (tester) async {
    await _pumpAdmin(tester, const Size(1300, 2600));
    await tester.tap(find.text('الطلاب'));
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

  testWidgets('phones get the sections as a scrolling row', (tester) async {
    await _pumpAdmin(tester, const Size(420, 1800));
    expect(find.byType(ChoiceChip), findsWidgets);
    expect(find.text('طالب مسجّل'), findsOneWidget);
  });

  testWidgets('the employee sees students and support only (guide v1.13)', (tester) async {
    await _pumpAdmin(tester, const Size(1300, 2600));
    final container = ProviderScope.containerOf(tester.element(find.byType(AdminScreen)));
    container.read(roleProvider.notifier).set(UserRole.employee);
    await tester.pumpAndSettle();
    expect(find.text('لوحة الموظف'), findsOneWidget);
    for (final t in AdminScreen.employeeTabs) {
      expect(find.text(t), findsWidgets);
    }
    expect(find.text('الأسعار والنسب'), findsNothing);
    expect(find.text('الفريق'), findsNothing);
    expect(find.text('طالب مسجّل'), findsNothing);
  });

  testWidgets('prices: limits, discounts and shares are editable (guide v1.13)', (tester) async {
    await _pumpAdmin(tester, const Size(1300, 3400));
    await tester.tap(find.text('الأسعار والنسب'));
    await tester.pumpAndSettle();
    expect(find.text('نسبة الأستاذ من اشتراك مادته (٪)'), findsOneWidget);
    expect(find.textContaining('نسبة المنصة بتنحسب لحالها: 40٪'), findsOneWidget);
  });
}
