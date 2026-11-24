import 'package:flutter/material.dart';

/// Electric identity (guide v1.6): white and a deep night variant, electric
/// blue as the main colour, violet beside it, and warm accents for what the
/// student achieves (orange streaks, mint for right answers, sun yellow).
abstract final class NoorColors {
  static const blue = Color(0xFF2F5BFF);
  static const violet = Color(0xFF7B5CFF);
  static const sun = Color(0xFFFFC93C);
  static const orange = Color(0xFFFF8A3D);
  static const mint = Color(0xFF16C79A);
  static const red = Color(0xFFFF4D6D);
  static const sky = Color(0xFF0EA5E9);

  /// The hero gradient (continue card, splash).
  static const heroGradient = LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: [Color(0xFF2F5BFF), Color(0xFF5B4DFF), Color(0xFF8A5CFF)],
  );

  static const splashGradient = RadialGradient(
    center: Alignment(0, -0.4),
    radius: 1.2,
    colors: [Color(0xFF3D63FF), Color(0xFF2340D9), Color(0xFF121B6B)],
  );

  // Light (default).
  static const paper = Color(0xFFF6F7FF);
  static const card = Color(0xFFFFFFFF);
  static const cardHigh = Color(0xFFEEF1FF);
  static const line = Color(0xFFE3E6F5);
  static const ink = Color(0xFF0F1330);
  static const inkMuted = Color(0xFF5E6488);

  // Night.
  static const night = Color(0xFF0E1230);
  static const nightCard = Color(0xFF171C45);
  static const nightHigh = Color(0xFF212859);
  static const nightLine = Color(0xFF2C3470);
  static const nightText = Color(0xFFF2F4FF);
  static const nightMuted = Color(0xFFA9B0DA);

  /// Blue that reads on the night background.
  static const blueOnNight = Color(0xFF8FA6FF);
}

abstract final class NoorFonts {
  /// Every text in the app.
  static const body = 'ReadexPro';

  /// The brand mark uses the same family, bold.
  static const brand = 'ReadexPro';
}

/// Colors that ThemeData has no slot for.
@immutable
class NoorPalette extends ThemeExtension<NoorPalette> {
  const NoorPalette({
    required this.accentText,
    required this.muted,
    required this.border,
    this.success = NoorColors.mint,
    this.warm = NoorColors.orange,
    this.violet = NoorColors.violet,
  });

  /// Blue for links, labels and highlights in text.
  final Color accentText;
  final Color muted;
  final Color border;

  /// Right answers, progress done.
  final Color success;

  /// Streaks, timers, the daily challenge.
  final Color warm;
  final Color violet;

  static const dark = NoorPalette(
    accentText: NoorColors.blueOnNight,
    muted: NoorColors.nightMuted,
    border: NoorColors.nightLine,
  );

  static const light = NoorPalette(
    accentText: NoorColors.blue,
    muted: NoorColors.inkMuted,
    border: NoorColors.line,
  );

  static NoorPalette of(BuildContext context) => Theme.of(context).extension<NoorPalette>()!;

  @override
  NoorPalette copyWith({Color? accentText, Color? muted, Color? border, Color? success, Color? warm, Color? violet}) =>
      NoorPalette(
        accentText: accentText ?? this.accentText,
        muted: muted ?? this.muted,
        border: border ?? this.border,
        success: success ?? this.success,
        warm: warm ?? this.warm,
        violet: violet ?? this.violet,
      );

  @override
  NoorPalette lerp(NoorPalette? other, double t) {
    if (other == null) return this;
    return NoorPalette(
      accentText: Color.lerp(accentText, other.accentText, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      border: Color.lerp(border, other.border, t)!,
      success: Color.lerp(success, other.success, t)!,
      warm: Color.lerp(warm, other.warm, t)!,
      violet: Color.lerp(violet, other.violet, t)!,
    );
  }
}

ThemeData buildNoorTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final palette = isDark ? NoorPalette.dark : NoorPalette.light;

  final scheme = isDark
      ? const ColorScheme(
          brightness: Brightness.dark,
          primary: NoorColors.blue,
          onPrimary: Colors.white,
          secondary: NoorColors.violet,
          onSecondary: Colors.white,
          secondaryContainer: NoorColors.nightHigh,
          onSecondaryContainer: NoorColors.blueOnNight,
          tertiary: NoorColors.mint,
          onTertiary: NoorColors.night,
          error: Color(0xFFFF7A90),
          onError: NoorColors.night,
          surface: NoorColors.night,
          onSurface: NoorColors.nightText,
          surfaceContainer: NoorColors.nightCard,
          surfaceContainerHigh: NoorColors.nightHigh,
          outline: NoorColors.nightLine,
          outlineVariant: NoorColors.nightLine,
        )
      : const ColorScheme(
          brightness: Brightness.light,
          primary: NoorColors.blue,
          onPrimary: Colors.white,
          secondary: NoorColors.violet,
          onSecondary: Colors.white,
          secondaryContainer: Color(0xFFDCE4FF),
          onSecondaryContainer: NoorColors.blue,
          tertiary: NoorColors.mint,
          onTertiary: NoorColors.ink,
          error: Color(0xFFD11A3F),
          onError: Colors.white,
          surface: NoorColors.paper,
          onSurface: NoorColors.ink,
          surfaceContainer: NoorColors.card,
          surfaceContainerHigh: NoorColors.cardHigh,
          outline: NoorColors.line,
          outlineVariant: NoorColors.line,
        );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: NoorFonts.body,
    scaffoldBackgroundColor: scheme.surface,
    extensions: [palette],
    // Smooth slide-and-fade between pages on every platform.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
      },
    ),
  );

  TextStyle? bold(TextStyle? s) => s?.copyWith(fontWeight: FontWeight.w700, color: scheme.onSurface);
  final text = base.textTheme;

  const buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16)));
  const buttonText = TextStyle(fontFamily: NoorFonts.body, fontWeight: FontWeight.w600, fontSize: 17);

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
        backgroundColor: NoorColors.blue,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(56),
        textStyle: buttonText,
        shape: buttonShape,
        elevation: 0,
      ).copyWith(
        // A soft blue glow that grows on press.
        shadowColor: const WidgetStatePropertyAll(Color(0x552F5BFF)),
        elevation: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.pressed) ? 1 : 6),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.onSurface,
        minimumSize: const Size.fromHeight(56),
        side: BorderSide(color: palette.border, width: 1.5),
        textStyle: buttonText,
        shape: buttonShape,
      ),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      side: BorderSide(color: palette.border),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: NoorColors.blue),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: NoorColors.ink,
      contentTextStyle: TextStyle(fontFamily: NoorFonts.body, color: Colors.white, fontSize: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
    ),
  );
}
