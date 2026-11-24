import 'package:flutter/material.dart';

import '../app/theme.dart';
import 'noor_icon.dart';

class NoorNavItem {
  const NoorNavItem(this.icon, this.label);

  final NoorIcons icon;
  final String label;
}

/// Bottom navigation (guide v1.6): a floating bar; the current tab's icon
/// lifts and a small blue pill slides under it.
class NoorNavBar extends StatelessWidget {
  const NoorNavBar({super.key, required this.items, required this.index, required this.onChanged});

  final List<NoorNavItem> items;
  final int index;
  final ValueChanged<int> onChanged;

  static const _spring = Cubic(0.2, 0.9, 0.25, 1.15);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    final dir = Directionality.of(context);
    final n = items.length;
    // -1 … 1 across the bar, mirrored for right-to-left.
    var x = n == 1 ? 0.0 : -1 + 2 * index / (n - 1);
    if (dir == TextDirection.rtl) x = -x;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: Container(
          height: 70,
          decoration: BoxDecoration(
            color: scheme.surfaceContainer,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: palette.border),
            boxShadow: [BoxShadow(color: NoorColors.ink.withValues(alpha: 0.10), blurRadius: 24, offset: const Offset(0, 8))],
          ),
          child: LayoutBuilder(
            builder: (context, c) {
              final slot = c.maxWidth / n;
              return Stack(
                children: [
                  AnimatedAlign(
                    duration: const Duration(milliseconds: 450),
                    curve: _spring,
                    alignment: Alignment(x, 1),
                    child: SizedBox(
                      width: slot,
                      child: Center(
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 7),
                          width: 26,
                          height: 4,
                          decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(4)),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < n; i++)
                        Expanded(
                          child: Semantics(
                            button: true,
                            selected: i == index,
                            label: items[i].label,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () => onChanged(i),
                              child: ExcludeSemantics(child: _item(items[i], i == index, palette)),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _item(NoorNavItem item, bool selected, NoorPalette palette) {
    final color = selected ? palette.accentText : palette.muted;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedSlide(
          duration: const Duration(milliseconds: 350),
          curve: _spring,
          offset: Offset(0, selected ? -0.12 : 0),
          child: AnimatedScale(
            duration: const Duration(milliseconds: 350),
            curve: _spring,
            scale: selected ? 1.12 : 1,
            child: NoorIcon(item.icon, size: 23, color: color, fillOpacity: selected ? 0.3 : 0.15, strokeWidth: selected ? 1.9 : 1.6),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          item.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11.5, fontWeight: selected ? FontWeight.w600 : FontWeight.w400, color: color),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}
