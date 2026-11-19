import 'package:flutter/material.dart';

import '../../widgets/noor_icon.dart';
import '../../widgets/noor_nav_bar.dart';
import 'account_tab.dart';
import 'coming_soon_tab.dart';
import 'home_tab.dart';

/// The signed-in student's app: five tabs with the bottom bar.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  static const items = [
    NoorNavItem(NoorIcons.home, 'الرئيسية'),
    NoorNavItem(NoorIcons.books, 'المواد'),
    NoorNavItem(NoorIcons.exam, 'الاختبارات'),
    NoorNavItem(NoorIcons.tutor, 'المدرس'),
    NoorNavItem(NoorIcons.user, 'حسابي'),
  ];

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _go(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _index,
          children: [
            HomeTab(onOpenTab: _go),
            const ComingSoonTab(
              icon: NoorIcons.books,
              title: 'المواد',
              message: 'هون رح تلاقي كل مادة بوحداتها ودروسها. أول المكثّفات نازلة قريباً.',
            ),
            const ComingSoonTab(
              icon: NoorIcons.exam,
              title: 'الاختبارات',
              message: 'اختبارات لكل وحدة ونماذج امتحانية، مع التصحيح الفوري.',
            ),
            const ComingSoonTab(
              icon: NoorIcons.tutor,
              title: 'المدرس الذكي',
              message: 'صوّر المسألة أو اكتب سؤالك، وبيشرحلك بأسلوب أستاذك.',
            ),
            const AccountTab(),
          ],
        ),
      ),
      bottomNavigationBar: NoorNavBar(items: HomeShell.items, index: _index, onChanged: _go),
    );
  }
}
