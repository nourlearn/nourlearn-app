import 'package:flutter/material.dart';

/// Black & gold identity (guide v1.1, replaces the "شعلة" palette of v1.0).
///
/// Gold is reserved for what matters: the main button, progress, the active
/// tab and the brand mark. Everything else is black, ivory and greys.
abstract final class NoorColors {
  static const black = Color(0xFF0D0D0F);
  static const surface = Color(0xFF17171B);
  static const surfaceHigh = Color(0xFF1F1F24);
  static const border = Color(0xFF2A2A30);

  static const ivory = Color(0xFFF3F0E8);
  static const ivoryMuted = Color(0xFFA8A399);

  /// Gold for fills (buttons, progress, icon). Text on it is black.
  static const gold = Color(0xFFC9A54C);

  /// Gold for text on black (passes contrast for normal text).
  static const goldOnDark = Color(0xFFD9B65C);

  /// Gold for text on light backgrounds (passes contrast on white).
  static const goldOnLight = Color(0xFF7A5C14);

  static const paper = Color(0xFFF7F5F0);
  static const paperBorder = Color(0xFFE6E1D6);
  static const ink = Color(0xFF141414);
  static const inkMuted = Color(0xFF5E5A52);
}

abstract final class NoorFonts {
  /// Every text in the app.
  static const body = 'Tajawal';

  /// The word «نور» in the brand mark only.
  static const brand = 'ReemKufi';
}

/// Colors that ThemeData has no slot for.
@immutable
class NoorPalette extends ThemeExtension<NoorPalette> {
  const NoorPalette({required this.goldText, required this.muted, required this.border});

  final Color goldText;
  final Color muted;
  final Color border;

  static const dark = NoorPalette(
    goldText: NoorColors.goldOnDark,
    muted: NoorColors.ivoryMuted,
    border: NoorColors.border,
  );

  static const light = NoorPalette(
    goldText: NoorColors.goldOnLight,
    muted: NoorColors.inkMuted,
    border: NoorColors.paperBorder,
  );

  static NoorPalette of(BuildContext context) => Theme.of(context).extension<NoorPalette>()!;

  @override
  NoorPalette copyWith({Color? goldText, Color? muted, Color? border}) => NoorPalette(
        goldText: goldText ?? this.goldText,
        muted: muted ?? this.muted,
        border: border ?? this.border,
      );

  @override
  NoorPalette lerp(NoorPalette? other, double t) {
    if (other == null) return this;
    return NoorPalette(
      goldText: Color.lerp(goldText, other.goldText, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      border: Color.lerp(border, other.border, t)!,
    );
  }
}

ThemeData buildNoorTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final palette = isDark ? NoorPalette.dark : NoorPalette.light;

  final scheme = isDark
      ? const ColorScheme(
          brightness: Brightness.dark,
          primary: NoorColors.gold,
          onPrimary: NoorColors.black,
          secondary: NoorColors.gold,
          onSecondary: NoorColors.black,
          error: Color(0xFFE58C7A),
          onError: NoorColors.black,
          surface: NoorColors.black,
          onSurface: NoorColors.ivory,
          surfaceContainer: NoorColors.surface,
          surfaceContainerHigh: NoorColors.surfaceHigh,
          outline: NoorColors.border,
          outlineVariant: NoorColors.border,
        )
      : const ColorScheme(
          brightness: Brightness.light,
          primary: NoorColors.gold,
          onPrimary: NoorColors.ink,
          secondary: NoorColors.gold,
          onSecondary: NoorColors.ink,
          error: Color(0xFFB3261E),
          onError: Colors.white,
          surface: NoorColors.paper,
          onSurface: NoorColors.ink,
          surfaceContainer: Colors.white,
          surfaceContainerHigh: Color(0xFFF1EDE4),
          outline: NoorColors.paperBorder,
          outlineVariant: NoorColors.paperBorder,
        );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: NoorFonts.body,
    scaffoldBackgroundColor: scheme.surface,
    extensions: [palette],
  );

  TextStyle? bold(TextStyle? s) => s?.copyWith(fontWeight: FontWeight.w700, color: scheme.onSurface);
  final text = base.textTheme;

  const buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12)));
  const buttonText = TextStyle(fontFamily: NoorFonts.body, fontWeight: FontWeight.w700, fontSize: 17);

  return base.copyWith(
    textTheme: text.copyWith(
      displaySmall: bold(text.displaySmall),
      headlineLarge: bold(text.headlineLarge),
      headlineMedium: bold(text.headlineMedium),
      headlineSmall: bold(text.headlineSmall),
      titleLarge: bold(text.titleLarge),
      titleMedium: bold(text.titleMedium),
    ),
    dividerTheme: DividerThemeData(color: palette.border, thickness: 1, space: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: NoorColors.gold,
        foregroundColor: isDark ? NoorColors.black : NoorColors.ink,
        minimumSize: const Size.fromHeight(56),
        textStyle: buttonText,
        shape: buttonShape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.onSurface,
        minimumSize: const Size.fromHeight(56),
        side: BorderSide(color: palette.border),
        textStyle: buttonText,
        shape: buttonShape,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: isDark ? NoorColors.surfaceHigh : NoorColors.ink,
      contentTextStyle: const TextStyle(fontFamily: NoorFonts.body, color: NoorColors.ivory, fontSize: 15),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
    ),
  );
}
