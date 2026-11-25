import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/intro/intro_overlay.dart';
import 'router.dart';
import 'theme.dart';
import 'theme_mode.dart';

class NoorApp extends ConsumerWidget {
  const NoorApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'منصة نور التعليمية',
      debugShowCheckedModeBanner: false,
      routerConfig: ref.watch(routerProvider),
      theme: buildNoorTheme(Brightness.light),
      darkTheme: buildNoorTheme(Brightness.dark),
      themeMode: ref.watch(themeModeProvider),
      // The opening scene plays over the first screen on every launch.
      builder: (context, child) => IntroGate(child: child ?? const SizedBox.shrink()),
      // Arabic only, right-to-left everywhere.
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
