import 'package:flutter/material.dart';

import '../app/theme.dart';

/// The logo (guide v1.6): a bold white «ن» on electric blue whose dot is a
/// glowing sun. Drawn in code so it stays sharp at any size.
class NoorLogo extends StatelessWidget {
  const NoorLogo({super.key, this.size = 40, this.glow = false, this.onBlue = false});

  final double size;

  /// A soft yellow halo around the sun (splash and welcome).
  final bool glow;

  /// White tile with a blue letter, for blue backgrounds.
  final bool onBlue;

  @override
  Widget build(BuildContext context) {
    final letter = onBlue ? NoorColors.blue : Colors.white;
    return Semantics(
      label: 'شعار منصة نون',
      image: true,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: onBlue ? Colors.white : null,
          gradient: onBlue
              ? null
              : const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [NoorColors.blue, Color(0xFF6B4DFF)],
                ),
          borderRadius: BorderRadius.circular(size * 0.3),
          boxShadow: glow ? [BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: size * 0.3, offset: Offset(0, size * 0.1))] : null,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: size * 0.14,
              child: Container(
                width: size * 0.17,
                height: size * 0.17,
                decoration: BoxDecoration(
                  color: NoorColors.sun,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: NoorColors.sun.withValues(alpha: glow ? 0.9 : 0.6), blurRadius: size * (glow ? 0.25 : 0.12))],
                ),
              ),
            ),
            Positioned(
              bottom: size * 0.02,
              child: ExcludeSemantics(
                child: Text(
                  'ں',
                  style: TextStyle(
                    fontFamily: NoorFonts.brand,
                    fontWeight: FontWeight.w700,
                    fontSize: size * 0.66,
                    height: 1.2,
                    color: letter,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The logo next to «منصة نون».
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 40, this.color});

  final double size;

  /// Text colour; defaults to the page's text colour.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        NoorLogo(size: size),
        SizedBox(width: size * 0.3),
        Text(
          'منصة نون',
          style: TextStyle(
            fontSize: size * 0.5,
            fontWeight: FontWeight.w700,
            color: color ?? Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}
