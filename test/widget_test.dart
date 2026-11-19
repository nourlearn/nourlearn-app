import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/app/app.dart';
import 'package:nourlearn/features/welcome/welcome_screen.dart';

void main() {
  testWidgets('Welcome screen shows the brand and both actions, right to left', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: NoorApp()));
    await tester.pump();

    expect(find.text('منصة نور'), findsOneWidget);
    expect(find.text('أستاذك معك،\nبأي ساعة.', findRichText: true), findsOneWidget);
    expect(find.text(WelcomeScreen.createAccount), findsOneWidget);
    expect(find.text(WelcomeScreen.signIn), findsOneWidget);

    final direction = Directionality.of(tester.element(find.text(WelcomeScreen.createAccount)));
    expect(direction, TextDirection.rtl);
  });

  testWidgets('Create account shows the coming-soon message', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: NoorApp()));
    await tester.pump();

    // The test window is shorter than a phone, so the button may be below the fold.
    await tester.ensureVisible(find.text(WelcomeScreen.createAccount));
    await tester.pump();
    await tester.tap(find.text(WelcomeScreen.createAccount));
    await tester.pump();

    expect(find.text('قريباً: إنشاء الحساب برقم الموبايل'), findsOneWidget);
  });

  testWidgets('Theme button switches between light and dark', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: NoorApp()));
    await tester.pump();

    // Test devices report a light system theme, so the app starts light.
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.system);
    expect(find.byIcon(Icons.dark_mode_outlined), findsOneWidget);

    await tester.tap(find.byType(IconButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.dark);
    expect(find.byIcon(Icons.light_mode_outlined), findsOneWidget);
  });
}
