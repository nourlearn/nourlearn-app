import 'package:flutter/material.dart';

/// "شعلة" palette from the project guide (section 11).
abstract final class NoorColors {
  /// Night navy: base color (titles, top bar, dark-mode background).
  static const navy = Color(0xFF1F1B4D);

  /// A slightly deeper navy for dark-mode surfaces behind cards.
  static const navyDeep = Color(0xFF16133A);

  /// Light yellow: important buttons and the logo.
  static const lightYellow = Color(0xFFFFB627);

  /// Warm orange: alerts, progress and achievements.
  /// Use as a fill with navy text; orange text on cream is hard to read.
  static const warmOrange = Color(0xFFFF7A45);

  /// Cream: light-mode background.
  static const cream = Color(0xFFFFF6E6);
}

abstract final class NoorFonts {
  /// Body text: clear on low-end phones.
  static const body = 'Tajawal';

  /// Titles and the logo: modern Kufi.
  static const display = 'ReemKufi';
}

ThemeData buildNoorTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;

  final scheme = isDark
      ? const ColorScheme(
          brightness: Brightness.dark,
          primary: NoorColors.lightYellow,
          onPrimary: NoorColors.navy,
          secondary: NoorColors.lightYellow,
          onSecondary: NoorColors.navy,
          tertiary: NoorColors.warmOrange,
          onTertiary: NoorColors.navy,
          error: Color(0xFFFF8A80),
          onError: NoorColors.navy,
          surface: NoorColors.navy,
          onSurface: NoorColors.cream,
          surfaceContainerHighest: NoorColors.navyDeep,
        )
      : const ColorScheme(
          brightness: Brightness.light,
          primary: NoorColors.navy,
          onPrimary: NoorColors.cream,
          secondary: NoorColors.lightYellow,
          onSecondary: NoorColors.navy,
          tertiary: NoorColors.warmOrange,
          onTertiary: NoorColors.navy,
          error: Color(0xFFB3261E),
          onError: Colors.white,
          surface: NoorColors.cream,
          onSurface: NoorColors.navy,
          surfaceContainerHighest: Color(0xFFF5E9D3),
        );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: NoorFonts.body,
    scaffoldBackgroundColor: scheme.surface,
  );

  TextStyle? display(TextStyle? style, double weight) => style?.copyWith(
        fontFamily: NoorFonts.display,
        fontWeight: FontWeight.w700,
        fontVariations: [FontVariation('wght', weight)],
        color: scheme.onSurface,
      );

  final text = base.textTheme;
  return base.copyWith(
    textTheme: text.copyWith(
      displayLarge: display(text.displayLarge, 700),
      displayMedium: display(text.displayMedium, 700),
      displaySmall: display(text.displaySmall, 700),
      headlineLarge: display(text.headlineLarge, 700),
      headlineMedium: display(text.headlineMedium, 700),
      headlineSmall: display(text.headlineSmall, 600),
      titleLarge: display(text.titleLarge, 600),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: NoorColors.lightYellow,
        foregroundColor: NoorColors.navy,
        minimumSize: const Size(200, 52),
        textStyle: const TextStyle(
          fontFamily: NoorFonts.body,
          fontWeight: FontWeight.w700,
          fontSize: 18,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: NoorColors.warmOrange,
      contentTextStyle: TextStyle(
        fontFamily: NoorFonts.body,
        color: NoorColors.navy,
        fontWeight: FontWeight.w500,
      ),
    ),
  );
}
