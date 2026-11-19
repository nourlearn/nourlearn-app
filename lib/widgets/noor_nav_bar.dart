import 'package:flutter/material.dart';

import '../app/theme.dart';
import 'noor_icon.dart';

class NoorNavItem {
  const NoorNavItem(this.icon, this.label);

  final NoorIcons icon;
  final String label;
}

/// Bottom navigation: the current tab sits on an amber pill.
class NoorNavBar extends StatelessWidget {
  const NoorNavBar({super.key, required this.items, required this.index, required this.onChanged});

  final List<NoorNavItem> items;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = NoorPalette.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? NoorColors.slateNav : scheme.surfaceContainer,
        border: Border(top: BorderSide(color: palette.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 10),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == index,
                    label: items[i].label,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => onChanged(i),
                      child: ExcludeSemantics(child: _item(items[i], i == index, scheme, palette)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(NoorNavItem item, bool selected, ColorScheme scheme, NoorPalette palette) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 56,
            height: 32,
            decoration: BoxDecoration(
              color: selected ? scheme.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: Alignment.center,
            child: NoorIcon(
              item.icon,
              size: 22,
              color: selected ? scheme.onPrimary : palette.muted,
              fillOpacity: selected ? 0 : 0.22,
              strokeWidth: 1.7,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? palette.accentText : palette.muted,
            ),
          ),
        ],
      ),
    );
  }
}
