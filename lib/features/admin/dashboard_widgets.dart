import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../billing/billing_widgets.dart';

/// Shared pieces of the admin and teacher dashboards (guide v1.12), so both
/// look the same.

Widget dashMuted(BuildContext context, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(text, style: TextStyle(fontSize: 14, color: NoorPalette.of(context).muted)),
    );


class DashKpi {
  const DashKpi(this.value, this.label, this.icon, this.color, this.section, {this.note, this.noteGood, this.alert = false});

  final String value;
  final String label;
  final IconData icon;
  final Color color;
  final String section;
  final String? note;
  final bool? noteGood;
  final bool alert;
}


class DashKpiTile extends StatelessWidget {
  const DashKpiTile({required this.data, required this.onTap});

  final DashKpi data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    return Material(
      color: scheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: data.alert ? data.color.withValues(alpha: 0.7) : palette.border, width: data.alert ? 1.4 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(color: data.color.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(12)),
                child: Icon(data.icon, color: data.color, size: 22),
              ),
              const SizedBox(height: 12),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(data.value, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 2),
              Text(data.label, maxLines: 2, style: TextStyle(fontSize: 13, color: palette.muted)),
              if (data.note != null) ...[
                const SizedBox(height: 6),
                Text(
                  data.note!,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: data.noteGood == false ? scheme.error : palette.success,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}


/// A titled card on the overview.
class DashCard extends StatelessWidget {
  const DashCard({required this.title, required this.icon, required this.child, this.action});

  final String title;
  final IconData icon;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: palette.accentText),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
              if (action != null) action!,
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}


class DashShareBar extends StatelessWidget {
  const DashShareBar({required this.label, required this.value, required this.total, required this.color});

  final String label;
  final int value;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final f = total == 0 ? 0.0 : value / total;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
              Text('$value · ${(f * 100).round()}%', style: TextStyle(fontSize: 12.5, color: palette.muted)),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: f,
              minHeight: 8,
              color: color,
              backgroundColor: color.withValues(alpha: 0.14),
            ),
          ),
        ],
      ),
    );
  }
}


class DashShortcut extends StatelessWidget {
  const DashShortcut({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(onPressed: onTap, icon: Icon(icon, size: 19), label: Text(label));
}

