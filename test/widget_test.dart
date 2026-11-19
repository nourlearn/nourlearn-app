import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/app/app.dart';
import 'package:nourlearn/app/session.dart';
import 'package:nourlearn/data/auth/demo_auth.dart';
import 'package:nourlearn/features/auth/phone_screen.dart';
import 'package:nourlearn/features/auth/profile_setup_screen.dart';
import 'package:nourlearn/features/home/account_tab.dart';
import 'package:nourlearn/features/welcome/welcome_screen.dart';
import 'package:nourlearn/widgets/noor_nav_bar.dart';

Widget _app() => ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(DemoAuthRepository(delay: Duration.zero))],
      child: const NoorApp(),
    );

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Welcome screen shows the brand and both actions, right to left', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('منصة نور'), findsOneWidget);
    expect(find.text('أستاذك معك،\nبأي ساعة.', findRichText: true), findsOneWidget);
    expect(find.text(WelcomeScreen.createAccount), findsOneWidget);
    expect(find.text(WelcomeScreen.signIn), findsOneWidget);

    final direction = Directionality.of(tester.element(find.text(WelcomeScreen.createAccount)));
    expect(direction, TextDirection.rtl);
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
    await _tap(tester, find.text(WelcomeScreen.createAccount));

    await tester.enterText(find.byType(TextField), '0114567');
    await _tap(tester, find.text(PhoneScreen.sendLabel));

    expect(find.text('رقم الموبايل لازم يبلّش بـ 09'), findsOneWidget);
    expect(find.text('رمز التأكيد'), findsNothing);
  });

  testWidgets('A new student signs up, fills the profile, lands home and signs out', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    // 1. Phone.
    await _tap(tester, find.text(WelcomeScreen.createAccount));
    await tester.enterText(find.byType(TextField), '٠٩٤٤١٢٣٤٥٦');
    await _tap(tester, find.text(PhoneScreen.sendLabel));
    expect(find.text('رمز التأكيد'), findsOneWidget);
    expect(find.textContaining(DemoAuthRepository.code), findsOneWidget);

    // 2. A wrong code shows an error and stays here.
    await tester.enterText(find.byType(TextField), '111111');
    await tester.pumpAndSettle();
    expect(find.textContaining('الرمز غلط، تأكّد منه وجرّب مرة تانية', findRichText: true), findsOneWidget);

    // The right code moves on to the profile step by itself.
    await tester.enterText(find.byType(TextField), DemoAuthRepository.code);
    await tester.pumpAndSettle();
    expect(find.text('خلّينا نتعرّف عليك'), findsOneWidget);

    // 3. Profile: submitting empty shows every error.
    await _tap(tester, find.text(ProfileSetupScreen.submitLabel));
    expect(find.text('اكتب اسمك الثلاثي'), findsOneWidget);
    expect(find.text('اختار محافظتك'), findsWidgets);

    await tester.enterText(find.byType(TextField).at(0), 'أحمد محمد الخطيب');
    await tester.enterText(find.byType(TextField).at(1), '0933111222');
    await _tap(tester, find.text('اختار محافظتك').first);
    await _tap(tester, find.text('دمشق'));
    await _tap(tester, find.text('شو حابب تدرس بالجامعة؟'));
    await _tap(tester, find.text('الطب البشري'));
    await _tap(tester, find.text(ProfileSetupScreen.submitLabel));

    // 4. Home, greeted by first name.
    expect(find.text('أحمد'), findsOneWidget);
    expect(find.byType(NoorNavBar), findsOneWidget);

    // 5. Account tab shows the details; signing out returns to welcome.
    await _tap(tester, find.descendant(of: find.byType(NoorNavBar), matching: find.text('حسابي')));
    expect(find.text('الطب البشري'), findsOneWidget);
    await _tap(tester, find.text(AccountTab.signOutLabel));
    expect(find.text(WelcomeScreen.createAccount), findsOneWidget);
  });
}
