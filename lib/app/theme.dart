import 'package:flutter/material.dart';

/// Slate & amber identity (guide v1.2).
///
/// Slate is the default look; a light cool-grey variant exists for daytime.
/// Amber is reserved for what matters: the main button, progress, the active
/// tab and the brand mark. Text on amber is dark slate.
abstract final class NoorColors {
  // Slate (default).
  static const slate = Color(0xFF263241);
  static const slateSurface = Color(0xFF2F3C4D);
  static const slateSurfaceHigh = Color(0xFF384659);
  static const slateBorder = Color(0xFF455468);
  static const slateNav = Color(0xFF212B38);
  static const slateText = Color(0xFFF1F3F5);
  static const slateMuted = Color(0xFFA7B2C0);

  /// Amber for fills (buttons, progress, icon).
  static const amber = Color(0xFFF2A93B);

  /// Text on amber fills.
  static const onAmber = Color(0xFF1E2733);

  /// Amber for text on slate.
  static const amberOnSlate = Color(0xFFF5B95C);

  // Light variant (cool grey, not white).
  static const mist = Color(0xFFE9EDF2);
  static const mistSurface = Color(0xFFF7F9FB);
  static const mistSurfaceHigh = Color(0xFFDDE3EA);
  static const mistBorder = Color(0xFFD3DAE3);
  static const ink = Color(0xFF1E2733);
  static const inkMuted = Color(0xFF556273);

  /// Amber for text on the light variant (passes contrast).
  static const amberOnMist = Color(0xFF9A5B0A);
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
  const NoorPalette({required this.accentText, required this.muted, required this.border});

  final Color accentText;
  final Color muted;
  final Color border;

  static const dark = NoorPalette(
    accentText: NoorColors.amberOnSlate,
    muted: NoorColors.slateMuted,
    border: NoorColors.slateBorder,
  );

  static const light = NoorPalette(
    accentText: NoorColors.amberOnMist,
    muted: NoorColors.inkMuted,
    border: NoorColors.mistBorder,
  );

  static NoorPalette of(BuildContext context) => Theme.of(context).extension<NoorPalette>()!;

  @override
  NoorPalette copyWith({Color? accentText, Color? muted, Color? border}) => NoorPalette(
        accentText: accentText ?? this.accentText,
        muted: muted ?? this.muted,
        border: border ?? this.border,
      );

  @override
  NoorPalette lerp(NoorPalette? other, double t) {
    if (other == null) return this;
    return NoorPalette(
      accentText: Color.lerp(accentText, other.accentText, t)!,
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
          primary: NoorColors.amber,
          onPrimary: NoorColors.onAmber,
          secondary: NoorColors.amber,
          onSecondary: NoorColors.onAmber,
          error: Color(0xFFF08A7A),
          onError: NoorColors.onAmber,
          surface: NoorColors.slate,
          onSurface: NoorColors.slateText,
          surfaceContainer: NoorColors.slateSurface,
          surfaceContainerHigh: NoorColors.slateSurfaceHigh,
          outline: NoorColors.slateBorder,
          outlineVariant: NoorColors.slateBorder,
        )
      : const ColorScheme(
          brightness: Brightness.light,
          primary: NoorColors.amber,
          onPrimary: NoorColors.onAmber,
          secondary: NoorColors.amber,
          onSecondary: NoorColors.onAmber,
          error: Color(0xFFB3261E),
          onError: Colors.white,
          surface: NoorColors.mist,
          onSurface: NoorColors.ink,
          surfaceContainer: NoorColors.mistSurface,
          surfaceContainerHigh: NoorColors.mistSurfaceHigh,
          outline: NoorColors.mistBorder,
          outlineVariant: NoorColors.mistBorder,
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
        backgroundColor: NoorColors.amber,
        foregroundColor: NoorColors.onAmber,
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
      backgroundColor: isDark ? NoorColors.slateSurfaceHigh : NoorColors.ink,
      contentTextStyle: const TextStyle(fontFamily: NoorFonts.body, color: NoorColors.slateText, fontSize: 15),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
    ),
  );
}
