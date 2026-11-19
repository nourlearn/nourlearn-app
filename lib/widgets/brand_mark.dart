import 'package:flutter/material.dart';

import '../app/theme.dart';

/// The app icon (Kufic seal with the open book) next to «منصة نور».
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.22),
          child: Image.asset(
            'assets/brand/logo.png',
            width: size,
            height: size,
            semanticLabel: 'شعار منصة نور',
          ),
        ),
        SizedBox(width: size * 0.3),
        Text(
          'منصة نور',
          style: TextStyle(
            fontSize: size * 0.55,
            fontWeight: FontWeight.w700,
            color: palette.accentText,
          ),
        ),
      ],
    );
  }
}
