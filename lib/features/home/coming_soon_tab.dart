import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../widgets/noor_icon.dart';

/// Placeholder for a tab whose content comes in a later phase.
class ComingSoonTab extends StatelessWidget {
  const ComingSoonTab({super.key, required this.icon, required this.title, required this.message});

  final NoorIcons icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(color: scheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(24)),
              alignment: Alignment.center,
              child: NoorIcon(icon, size: 38),
            ),
            const SizedBox(height: 20),
            Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15.5, height: 1.7, color: palette.muted),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'قريباً',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: palette.accentText),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
