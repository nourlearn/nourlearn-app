import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/app/app.dart';
import 'package:nourlearn/app/billing_state.dart';
import 'package:nourlearn/app/learning.dart';
import 'package:nourlearn/app/session.dart';
import 'package:nourlearn/data/auth/demo_auth.dart';
import 'package:nourlearn/data/billing/demo_billing.dart';
import 'package:nourlearn/data/content/demo_content.dart';
import 'package:nourlearn/features/auth/phone_screen.dart';
import 'package:nourlearn/features/billing/payment_screen.dart';
import 'package:nourlearn/features/billing/plans_screen.dart';
import 'package:nourlearn/features/billing/subscription_screen.dart';
import 'package:nourlearn/features/auth/profile_setup_screen.dart';
import 'package:nourlearn/features/home/account_tab.dart';
import 'package:nourlearn/features/lesson/lesson_screen.dart';
import 'package:nourlearn/features/subjects/subjects_tab.dart';
import 'package:nourlearn/features/welcome/welcome_screen.dart';
import 'package:nourlearn/widgets/noor_nav_bar.dart';

Widget _app() => ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(DemoAuthRepository(delay: Duration.zero)),
        contentRepositoryProvider.overrideWithValue(DemoContentRepository(delay: Duration.zero)),
        billingRepositoryProvider.overrideWithValue(DemoBillingRepository(delay: Duration.zero)),
      ],
      child: const NoorApp(),
    );

Future<void> _tap(WidgetTester tester, Finder finder) async {
  // Lazy lists only build what is near the screen: scroll until it exists.
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(finder, 250, scrollable: find.byType(Scrollable).first);
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _nav(String label) => find.descendant(of: find.byType(NoorNavBar), matching: find.text(label));

void main() {
  testWidgets('Welcome screen: brand, Google first, phone second, right to left', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('منصة نور'), findsOneWidget);
    expect(find.text('أستاذك معك،\nبأي ساعة.', findRichText: true), findsOneWidget);
    expect(find.text(WelcomeScreen.google), findsOneWidget);
    expect(find.text(WelcomeScreen.phone), findsOneWidget);
    expect(Directionality.of(tester.element(find.text(WelcomeScreen.google))), TextDirection.rtl);
  });

  testWidgets('Starts in slate; the theme button switches to light', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.dark);
    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.light);
  });

  testWidgets('Phone step rejects a wrong number with a clear message', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await _tap(tester, find.text(WelcomeScreen.phone));

    await tester.enterText(find.byType(TextField), '0114567');
    await _tap(tester, find.text(PhoneScreen.sendLabel));

    expect(find.text('رقم الموبايل لازم يبلّش بـ 09'), findsOneWidget);
    expect(find.text('رمز التأكيد'), findsNothing);
  });

  testWidgets('Phone sign-up: code, profile, home, sign out', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await _tap(tester, find.text(WelcomeScreen.phone));
    await tester.enterText(find.byType(TextField), '٠٩٤٤١٢٣٤٥٦');
    await _tap(tester, find.text(PhoneScreen.sendLabel));
    expect(find.text('رمز التأكيد'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '111111');
    await tester.pumpAndSettle();
    expect(find.textContaining('الرمز غلط، تأكّد منه وجرّب مرة تانية', findRichText: true), findsOneWidget);

    await tester.enterText(find.byType(TextField), DemoAuthRepository.code);
    await tester.pumpAndSettle();
    expect(find.text('خلّينا نتعرّف عليك'), findsOneWidget);
    // Verified by SMS: no extra phone field.
    expect(find.text('رقم موبايلك'), findsNothing);

    await _tap(tester, find.text(ProfileSetupScreen.submitLabel));
    expect(find.text('اكتب اسمك الثلاثي'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'أحمد محمد الخطيب');
    await tester.enterText(find.byType(TextField).at(1), '0933111222');
    await _tap(tester, find.text('اختار محافظتك').first);
    await _tap(tester, find.text('دمشق'));
    await _tap(tester, find.text('شو حابب تدرس بالجامعة؟'));
    await _tap(tester, find.text('الطب البشري'));
    await _tap(tester, find.text(ProfileSetupScreen.submitLabel));

    expect(find.text('أحمد'), findsOneWidget);

    await _tap(tester, _nav('حسابي'));
    expect(find.text('الطب البشري'), findsOneWidget);
    await _tap(tester, find.text(AccountTab.signOutLabel));
    expect(find.text(WelcomeScreen.google), findsOneWidget);
  });

  testWidgets('Google sign-up asks for the phone; a free lesson opens, the next is locked', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await _tap(tester, find.text(WelcomeScreen.google));
    expect(find.text('خلّينا نتعرّف عليك'), findsOneWidget);
    expect(find.text('رقم موبايلك'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'سارة أحمد العلي');
    await tester.enterText(find.byType(TextField).at(1), '0944123456');
    await tester.enterText(find.byType(TextField).at(2), '0944123456');
    await _tap(tester, find.text('اختار محافظتك'));
    await _tap(tester, find.text('حلب'));
    await _tap(tester, find.text('شو حابب تدرس بالجامعة؟'));
    await _tap(tester, find.text('الصيدلة'));
    await _tap(tester, find.text(ProfileSetupScreen.submitLabel));
    // The parent's number must differ from the student's.
    expect(find.text('هاد رقمك إنت. اكتب رقم أبوك أو أمك'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(2), '0933111222');
    await _tap(tester, find.text(ProfileSetupScreen.submitLabel));
    expect(find.text('سارة'), findsOneWidget);

    await _tap(tester, _nav('المواد'));
    await _tap(tester, find.descendant(of: find.byType(SubjectsTab), matching: find.text('الرياضيات')));
    expect(find.text('تقدّمك بالمادة'), findsOneWidget);

    await _tap(tester, find.text('النهايات والاستمرار: الجزء الأول'));
    expect(find.text(LessonScreen.doneLabel), findsOneWidget);
    await _tap(tester, find.text(LessonScreen.doneLabel));
    expect(find.text('خلص ✓'), findsOneWidget);

    await _tap(tester, find.text(LessonScreen.nextLabel));
    expect(find.text('هالدرس للمشتركين'), findsOneWidget);

    // Subscribe to this subject with Sham Cash, then play the staff member.
    await _tap(tester, find.text('اشترك'));
    expect(find.text('اختار اشتراكك'), findsOneWidget);
    await _tap(tester, find.text(PlansScreen.continueLabel));
    expect(find.text('الدفع'), findsOneWidget);
    await _tap(tester, find.text(PaymentScreen.submitLabel));
    expect(find.text('اكتب رقم العملية من إشعار التحويل'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'SC123456');
    await _tap(tester, find.text(PaymentScreen.submitLabel));
    expect(find.text('اشتراكي'), findsOneWidget);
    expect(find.text('بانتظار التفعيل'), findsOneWidget);
    await _tap(tester, find.text(SubscriptionScreen.demoApproveLabel));
    expect(find.text('مفعّل'), findsOneWidget);
    expect(find.textContaining('باقي'), findsOneWidget);
  });
}
