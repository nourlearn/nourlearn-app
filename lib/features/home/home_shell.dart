import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/shell_state.dart';

import '../../app/theme.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/noor_icon.dart';
import '../../widgets/noor_nav_bar.dart';
import 'account_tab.dart';
import 'home_tab.dart';
import '../exams/quiz_list.dart';
import '../subjects/subjects_tab.dart';
import '../tutor/tutor_view.dart';

/// The signed-in student's app: five tabs. Phones get the floating bottom
/// bar; computers and the web (900 px and wider) get a side bar.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  static const items = [
    NoorNavItem(NoorIcons.home, 'الرئيسية'),
    NoorNavItem(NoorIcons.books, 'المواد'),
    NoorNavItem(NoorIcons.exam, 'الاختبارات'),
    NoorNavItem(NoorIcons.tutor, 'المدرس'),
    NoorNavItem(NoorIcons.user, 'حسابي'),
  ];

  /// Screens at least this wide use the computer layout.
  static const wideFrom = 900.0;

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  void _go(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final pages = IndexedStack(
      index: _index,
      children: [
        HomeTab(onOpenTab: _go),
        const SubjectsTab(),
        const ExamsTab(),
        const TutorView(),
        const AccountTab(),
      ],
    );
    final wide = MediaQuery.sizeOf(context).width >= HomeShell.wideFrom;
    if (wide) {
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              _SideBar(index: _index, onChanged: _go),
              Expanded(child: pages),
            ],
          ),
        ),
      );
    }
    // While the student writes (phone keyboard or the tutor's math keyboard)
    // the bottom bar steps aside to give them the space.
    final writing = MediaQuery.viewInsetsOf(context).bottom > 0 || (_index == 3 && ref.watch(mathKeyboardOpenProvider));
    return Scaffold(
      extendBody: true,
      body: SafeArea(
        bottom: writing,
        child: AnimatedPadding(
          duration: const Duration(milliseconds: 220),
          // The floating bar is 80 px plus the phone's own bottom edge
          // (gesture bar), so nothing sits under it.
          padding: EdgeInsets.only(bottom: writing ? 0 : 84 + MediaQuery.viewPaddingOf(context).bottom),
          child: pages,
        ),
      ),
      bottomNavigationBar: writing ? null : NoorNavBar(items: HomeShell.items, index: _index, onChanged: _go),
    );
  }
}

/// Computer navigation: the logo, then the five sections; the current one
/// sits on a soft blue pill that slides between them.
class _SideBar extends StatelessWidget {
  const _SideBar({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  static const _itemHeight = 54.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    return Container(
      width: 248,
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        border: BorderDirectional(end: BorderSide(color: palette.border)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(padding: EdgeInsetsDirectional.only(start: 6), child: BrandMark(size: 40)),
          const SizedBox(height: 30),
          SizedBox(
            height: _itemHeight * HomeShell.items.length,
            child: Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 420),
                  curve: const Cubic(0.2, 0.9, 0.25, 1.15),
                  top: index * _itemHeight,
                  left: 0,
                  right: 0,
                  height: _itemHeight - 6,
                  child: Container(
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                Column(
                  children: [
                    for (var i = 0; i < HomeShell.items.length; i++)
                      SizedBox(
                        height: _itemHeight,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Semantics(
                            button: true,
                            selected: i == index,
                            label: HomeShell.items[i].label,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () => onChanged(i),
                              child: ExcludeSemantics(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 14),
                                  child: Row(
                                    children: [
                                      AnimatedScale(
                                        duration: const Duration(milliseconds: 300),
                                        scale: i == index ? 1.12 : 1,
                                        child: NoorIcon(
                                          HomeShell.items[i].icon,
                                          size: 22,
                                          color: i == index ? palette.accentText : palette.muted,
                                          fillOpacity: i == index ? 0.3 : 0.15,
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Text(
                                        HomeShell.items[i].label,
                                        style: TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: i == index ? FontWeight.w700 : FontWeight.w500,
                                          color: i == index ? palette.accentText : scheme.onSurface,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(gradient: NoorColors.heroGradient, borderRadius: BorderRadius.circular(20)),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('أستاذك معك، في أي ساعة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
                SizedBox(height: 4),
                Text('اسأل المدرس الذكي عن أي مسألة', style: TextStyle(color: Colors.white, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
