import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/app/app.dart';
import 'package:nourlearn/features/welcome/welcome_screen.dart';

void main() {
  testWidgets('Welcome screen shows the brand, right to left', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: NoorApp()));
    await tester.pump();

    expect(find.text(WelcomeScreen.appName), findsOneWidget);
    expect(find.text(WelcomeScreen.slogan), findsOneWidget);
    expect(find.text('يلا نبلّش'), findsOneWidget);

    final direction = Directionality.of(tester.element(find.text(WelcomeScreen.appName)));
    expect(direction, TextDirection.rtl);
  });

  testWidgets('Start button shows the coming-soon message', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: NoorApp()));
    await tester.pump();

    await tester.tap(find.text('يلا نبلّش'));
    await tester.pump();

    expect(find.text('قريباً: تسجيل الدخول وبداية الدراسة'), findsOneWidget);
  });

  testWidgets('Theme button switches between light and dark', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: NoorApp()));
    await tester.pump();

    // Test devices report a light system theme, so the app starts light.
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.system);
    expect(find.byIcon(Icons.dark_mode_rounded), findsOneWidget);

    await tester.tap(find.byType(IconButton));
    // One frame to rebuild, then let the theme fade finish.
    // (pumpAndSettle would never return: the lantern breathes forever.)
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.dark);
    expect(find.byIcon(Icons.light_mode_rounded), findsOneWidget);
  });
}
