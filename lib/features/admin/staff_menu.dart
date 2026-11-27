import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/backend.dart';
import '../../app/session.dart';
import '../../app/studio_state.dart';
import '../../app/theme_mode.dart';
import '../../domain/studio.dart';
import '../../widgets/brand_mark.dart';

/// The team member's corner on their own dashboard (guide v1.9): who is
/// signed in, settings, night mode and sign-out. Team members never pass
/// through the student app.
class StaffMenu extends ConsumerWidget {
  const StaffMenu({super.key});

  static const signOutLabel = 'تسجيل الخروج';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final session = ref.watch(sessionProvider);
    final name = session.profile?.fullName ?? session.user?.displayName ?? '';
    final role = ref.watch(roleProvider);
    final demo = ref.watch(isDemoProvider);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final roleName = switch (role) {
      UserRole.admin => 'الإدارة',
      UserRole.teacher => 'أستاذ',
      UserRole.director => 'مدير المعهد',
      UserRole.student => 'طالب',
      UserRole.employee => 'موظف',
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const NoorLogo(size: 34),
        const SizedBox(width: 6),
        PopupMenuButton<String>(
          tooltip: 'حسابي',
          position: PopupMenuPosition.under,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          onSelected: (v) {
            switch (v) {
              case 'settings':
                context.push('/settings');
              case 'theme':
                ref.read(themeModeProvider.notifier).toggle(Theme.of(context).brightness);
              case 'student':
                ref.read(roleProvider.notifier).set(UserRole.student);
                context.go('/');
              case 'out':
                ref.read(sessionProvider.notifier).signOut();
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              enabled: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: TextStyle(fontWeight: FontWeight.w700, color: scheme.onSurface)),
                  Text(roleName, style: TextStyle(fontSize: 12.5, color: scheme.primary)),
                ],
              ),
            ),
            const PopupMenuDivider(),
            const PopupMenuItem(value: 'settings', child: ListTile(leading: Icon(Icons.settings_outlined), title: Text('الإعدادات'))),
            PopupMenuItem(
              value: 'theme',
              child: ListTile(
                leading: Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
                title: Text(dark ? 'الوضع الفاتح' : 'الوضع الليلي'),
              ),
            ),
            if (demo)
              const PopupMenuItem(value: 'student', child: ListTile(leading: Icon(Icons.school_outlined), title: Text('رجوع لتطبيق الطالب (تجربة)'))),
            PopupMenuItem(
              value: 'out',
              child: ListTile(
                leading: Icon(Icons.logout_rounded, color: scheme.error),
                title: Text(signOutLabel, style: TextStyle(color: scheme.error)),
              ),
            ),
          ],
          child: CircleAvatar(
            radius: 20,
            backgroundColor: scheme.surfaceContainerHigh,
            child: Text(
              name.isEmpty ? '؟' : name.characters.first,
              style: TextStyle(fontWeight: FontWeight.w700, color: scheme.primary),
            ),
          ),
        ),
      ],
    );
  }
}
