import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/motion.dart';
import 'staff_menu.dart';

/// A group of dashboard sections: one place on the bottom bar (phones) or
/// one heading in the side bar (computers).
class StaffGroup {
  const StaffGroup(this.label, this.icon, this.sections, {this.color = NoorColors.blue});

  final String label;
  final IconData icon;
  final List<String> sections;

  /// The group's own colour: its section strip and side bar heading.
  final Color color;
}

/// The frame both team dashboards share (guide v1.13): the platform logo and
/// the ☰ menu on top, the groups on a coloured bar at the bottom (a side bar
/// on computers), and the current group's sections as a row of buttons.
/// The phone's back button steps back inside the dashboard before it ever
/// leaves the app.
class StaffShell extends StatelessWidget {
  const StaffShell({
    super.key,
    required this.groups,
    required this.icons,
    required this.current,
    required this.onOpen,
    required this.body,
    this.badges = const {},
    this.menu = const [],
    this.sideTop,
    this.topTitle,
    this.innerDepth = false,
    this.onInnerBack,
  });

  final List<StaffGroup> groups;
  final Map<String, IconData> icons;
  final String current;
  final ValueChanged<String> onOpen;
  final Widget body;

  /// Red counters by section name.
  final Map<String, int> badges;

  /// Extra lines in the ☰ menu.
  final List<StaffMenuItem> menu;

  /// Shown under the logo on the computer side bar (e.g. the subject).
  final Widget? sideTop;

  /// Replaces the logo on the phone's top bar (e.g. a subject picker).
  final Widget? topTitle;

  /// True while the body is inside one of its own levels (a unit inside a
  /// section): back goes there first, through [onInnerBack].
  final bool innerDepth;
  final VoidCallback? onInnerBack;

  static const wideFrom = 900.0;

  String get home => groups.first.sections.first;

  StaffGroup groupOf(String section) => groups.firstWhere((g) => g.sections.contains(section), orElse: () => groups.first);

  int _groupBadge(StaffGroup g) => g.sections.fold(0, (n, s) => n + (badges[s] ?? 0));

  void _back() {
    if (innerDepth && onInnerBack != null) {
      onInnerBack!();
    } else if (current != home) {
      onOpen(home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= wideFrom;
    final group = groupOf(current);
    final strip = group.sections.length > 1
        ? _SectionStrip(group: group, current: current, icons: icons, badges: badges, onOpen: onOpen)
        : null;

    final Widget page;
    if (wide) {
      page = Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              _SideBar(groups: groups, icons: icons, current: current, badges: badges, onOpen: onOpen, top: sideTop),
              Expanded(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(28, 14, 28, 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(current,
                                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
                          ),
                          StaffMenuButton(extra: menu),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(28, 10, 28, 32),
                        children: [
                          Align(
                            alignment: AlignmentDirectional.topStart,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 1200),
                              child: FadeSlideIn(key: ValueKey(current), child: body),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      page = Scaffold(
        extendBody: true,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: topTitle ?? const BrandMark(size: 34),
                      ),
                    ),
                    StaffMenuButton(extra: menu),
                  ],
                ),
              ),
              if (strip != null) strip,
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, (groups.length > 1 ? 100 : 24) + MediaQuery.viewPaddingOf(context).bottom),
                  children: [FadeSlideIn(key: ValueKey(current), child: body)],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar:
            groups.length > 1 ? _BottomBar(groups: groups, current: group, badgeOf: _groupBadge, onOpen: onOpen) : null,
      );
    }

    return PopScope(
      canPop: !innerDepth && current == home,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _back();
      },
      child: page,
    );
  }
}

/// The phone's bottom bar: a blue-to-violet band with the groups.
class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.groups, required this.current, required this.badgeOf, required this.onOpen});

  final List<StaffGroup> groups;
  final StaffGroup current;
  final int Function(StaffGroup) badgeOf;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return Container(
      margin: EdgeInsets.fromLTRB(12, 0, 12, 10 + bottom),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(colors: [NoorColors.blue, NoorColors.violet]),
        boxShadow: [BoxShadow(color: NoorColors.blue.withValues(alpha: 0.35), blurRadius: 18, offset: const Offset(0, 6))],
      ),
      child: Row(
        children: [
          for (final g in groups)
            Expanded(
              child: _BarItem(
                group: g,
                selected: identical(g, current),
                badge: badgeOf(g),
                onTap: () => onOpen(g.sections.first),
              ),
            ),
        ],
      ),
    );
  }
}

class _BarItem extends StatelessWidget {
  const _BarItem({required this.group, required this.selected, required this.badge, required this.onTap});

  final StaffGroup group;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? NoorColors.blue : Colors.white.withValues(alpha: 0.85);
    return Semantics(
      selected: selected,
      button: true,
      label: group.label,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Badge(
                isLabelVisible: badge > 0,
                label: Text('$badge'),
                child: Icon(group.icon, size: 23, color: fg),
              ),
              const SizedBox(height: 3),
              Text(
                group.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The current group's sections, as buttons under the top bar.
class _SectionStrip extends StatelessWidget {
  const _SectionStrip({required this.group, required this.current, required this.icons, required this.badges, required this.onOpen});

  final StaffGroup group;
  final String current;
  final Map<String, IconData> icons;
  final Map<String, int> badges;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    return SizedBox(
      height: 50,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        children: [
          for (final s in group.sections)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Badge(
                isLabelVisible: (badges[s] ?? 0) > 0,
                label: Text('${badges[s] ?? 0}'),
                child: ChoiceChip(
                  avatar: Icon(icons[s], size: 18, color: s == current ? Colors.white : group.color),
                  label: Text(s),
                  selected: s == current,
                  showCheckmark: false,
                  selectedColor: group.color,
                  labelStyle: TextStyle(
                    fontWeight: s == current ? FontWeight.w700 : FontWeight.w500,
                    color: s == current ? Colors.white : null,
                  ),
                  side: BorderSide(color: s == current ? group.color : palette.border),
                  onSelected: (_) => onOpen(s),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Computers: the groups as headings, each in its own colour.
class _SideBar extends StatelessWidget {
  const _SideBar({required this.groups, required this.icons, required this.current, required this.badges, required this.onOpen, this.top});

  final List<StaffGroup> groups;
  final Map<String, IconData> icons;
  final String current;
  final Map<String, int> badges;
  final ValueChanged<String> onOpen;
  final Widget? top;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    return Container(
      width: 260,
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        border: BorderDirectional(end: BorderSide(color: palette.border)),
      ),
      child: Column(
        children: [
          Container(height: 5, decoration: const BoxDecoration(gradient: LinearGradient(colors: [NoorColors.blue, NoorColors.violet]))),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 20, 14, 22),
              children: [
                const Padding(padding: EdgeInsetsDirectional.only(start: 6), child: BrandMark(size: 36)),
                if (top != null) ...[const SizedBox(height: 14), Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: top)],
                for (final g in groups) ...[
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(10, 18, 10, 6),
                    child: Row(
                      children: [
                        Container(width: 4, height: 14, decoration: BoxDecoration(color: g.color, borderRadius: BorderRadius.circular(2))),
                        const SizedBox(width: 8),
                        Text(g.label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: g.color)),
                      ],
                    ),
                  ),
                  for (final t in g.sections)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Material(
                        color: t == current ? g.color.withValues(alpha: 0.16) : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => onOpen(t),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                            child: Row(
                              children: [
                                Icon(icons[t], size: 20, color: t == current ? g.color : palette.muted),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    t,
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: t == current ? FontWeight.w700 : FontWeight.w500,
                                      color: t == current ? palette.accentText : null,
                                    ),
                                  ),
                                ),
                                if ((badges[t] ?? 0) > 0)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(color: NoorColors.red, borderRadius: BorderRadius.circular(10)),
                                    child: Text('${badges[t]}',
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The greeting at the top of a dashboard's home: photo, name and a line.
class StaffGreeting extends StatelessWidget {
  const StaffGreeting({super.key, required this.title, required this.subtitle, this.trailing});

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [NoorColors.blue.withValues(alpha: 0.16), NoorColors.violet.withValues(alpha: 0.10)],
        ),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [NoorColors.blue, NoorColors.sun]),
            ),
            child: const StaffAvatar(size: 56),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text(subtitle, style: TextStyle(fontSize: 13.5, color: palette.muted)),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
