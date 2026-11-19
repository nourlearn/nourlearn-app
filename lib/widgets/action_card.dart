import 'package:flutter/material.dart';

import '../app/theme.dart';
import 'noor_icon.dart';

/// A tappable card: icon, title, one line, arrow.
class ActionCard extends StatelessWidget {
  const ActionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.highlight = false,
  });

  final NoorIcons icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    return Material(
      color: highlight ? scheme.surfaceContainerHigh : scheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: highlight ? scheme.primary.withValues(alpha: 0.6) : palette.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: highlight ? scheme.primary : scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: NoorIcon(
                  icon,
                  size: 24,
                  color: highlight ? scheme.onPrimary : null,
                  fillOpacity: highlight ? 0 : 0.45,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text(subtitle, style: TextStyle(fontSize: 13, color: palette.muted)),
                  ],
                ),
              ),
              NoorIcon(NoorIcons.forward, size: 18, color: palette.muted),
            ],
          ),
        ),
      ),
    );
  }
}
