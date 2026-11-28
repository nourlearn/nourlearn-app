import 'package:flutter/material.dart';

import '../app/theme.dart';
import 'noor_icon.dart';

class SegmentItem {
  const SegmentItem(this.label, {this.icon});

  final String label;
  final NoorIcons? icon;
}

/// Pill-shaped tabs inside one rounded box; the current one is raised.
class NoorSegmented extends StatelessWidget {
  const NoorSegmented({super.key, required this.items, required this.index, required this.onChanged});

  final List<SegmentItem> items;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == index,
                child: Material(
                  color: i == index ? scheme.surfaceContainerHigh : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => onChanged(i),
                    child: SizedBox(
                      height: 40,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (items[i].icon != null) ...[
                            NoorIcon(
                              items[i].icon!,
                              size: 17,
                              color: i == index ? scheme.onSurface : palette.muted,
                              fillOpacity: i == index ? 0.45 : 0.15,
                            ),
                            const SizedBox(width: 6),
                          ],
                          Flexible(
                            child: Text(
                              items[i].label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: i == index ? FontWeight.w700 : FontWeight.w500,
                                color: i == index ? scheme.onSurface : palette.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Spinner or a friendly error for data that is still loading.
class AsyncStateView extends StatelessWidget {
  const AsyncStateView({super.key, this.error});

  final Object? error;

  @override
  Widget build(BuildContext context) {
    if (error == null) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Text(
        'تعذّر تحميل المحتوى. تأكّد من الاتصال بالإنترنت وحاول مرة أخرى.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 15, color: NoorPalette.of(context).muted, height: 1.6),
      ),
    );
  }
}
