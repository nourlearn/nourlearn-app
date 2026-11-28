import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/backend.dart';
import '../../app/session.dart';
import '../../app/staff_state.dart';
import '../../app/studio_state.dart';
import '../../app/theme.dart';
import '../../app/theme_mode.dart';
import '../../domain/studio.dart';

/// The role's name as the team sees it.
String roleTitle(UserRole role) => switch (role) {
      UserRole.admin => 'الإدارة',
      UserRole.teacher => 'أستاذ المادة',
      UserRole.director => 'مدير المعهد',
      UserRole.student => 'طالب',
    };

/// The team member's picture: the Google account photo, or the first letter
/// of their name on a soft blue circle (guide v1.13).
class StaffAvatar extends ConsumerWidget {
  const StaffAvatar({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(staffDisplayNameProvider);
    final photo = ref.watch(sessionProvider.select((s) => s.user?.photoUrl));
    final letter = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: [NoorColors.blue, NoorColors.violet]),
      ),
      child: Text(
        name.isEmpty ? '؟' : name.characters.first,
        style: TextStyle(fontSize: size * 0.42, fontWeight: FontWeight.w700, color: Colors.white),
      ),
    );
    if (photo == null || photo.isEmpty) return letter;
    return ClipOval(
      child: Image.network(
        photo,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) => letter,
      ),
    );
  }
}

/// One extra line in the ☰ menu (e.g. the teacher's «هيكل المادة»).
class StaffMenuItem {
  const StaffMenuItem(this.icon, this.label, this.onTap);

  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

/// The ☰ button at the top of every team dashboard (guide v1.13). It replaces
/// the logo and the account circle that used to sit there.
class StaffMenuButton extends ConsumerWidget {
  const StaffMenuButton({super.key, this.extra = const []});

  static const tooltip = 'القائمة';
  static const signOutLabel = 'تسجيل الخروج';

  final List<StaffMenuItem> extra;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerHigh,
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        onPressed: () => showStaffMenu(context, extra: extra),
        icon: const Icon(Icons.menu_rounded),
      ),
    );
  }
}

/// The menu itself: who is signed in, then the settings.
Future<void> showStaffMenu(BuildContext context, {List<StaffMenuItem> extra = const []}) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _StaffMenuSheet(extra: extra),
    );

class _StaffMenuSheet extends ConsumerWidget {
  const _StaffMenuSheet({required this.extra});

  final List<StaffMenuItem> extra;

  Future<void> _rename(BuildContext context, WidgetRef ref) async {
    final c = TextEditingController(text: ref.read(staffDisplayNameProvider));
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('الاسم الظاهر'),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'مثال: نور الدين ملقط'),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(context, c.text), child: const Text('حفظ')),
        ],
      ),
    );
    if (name != null) ref.read(staffNameProvider.notifier).set(name);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    final name = ref.watch(staffDisplayNameProvider);
    final email = ref.watch(sessionProvider.select((s) => s.user?.email)) ?? '';
    final role = ref.watch(roleProvider);
    final demo = ref.watch(isDemoProvider);
    final dark = Theme.of(context).brightness == Brightness.dark;

    void close() => Navigator.of(context).pop();

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: LinearGradient(
                  colors: [NoorColors.blue.withValues(alpha: 0.14), NoorColors.violet.withValues(alpha: 0.14)],
                ),
              ),
              child: Row(
                children: [
                  const StaffAvatar(size: 58),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name.isEmpty ? 'حسابي' : name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(roleTitle(role), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: palette.accentText)),
                        if (email.isNotEmpty)
                          Text(email,
                              textDirection: TextDirection.ltr,
                              style: TextStyle(fontSize: 12.5, color: palette.muted),
                              overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.badge_outlined),
              title: const Text('تعديل الاسم الظاهر'),
              onTap: () => _rename(context, ref),
            ),
            SwitchListTile(
              secondary: Icon(dark ? Icons.dark_mode_outlined : Icons.light_mode_outlined),
              title: const Text('الوضع الليلي'),
              value: dark,
              onChanged: (_) => ref.read(themeModeProvider.notifier).toggle(Theme.of(context).brightness),
            ),
            for (final e in extra)
              ListTile(
                leading: Icon(e.icon),
                title: Text(e.label),
                onTap: () {
                  close();
                  e.onTap();
                },
              ),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('الإعدادات'),
              onTap: () {
                close();
                context.push('/settings');
              },
            ),
            if (demo)
              ListTile(
                leading: const Icon(Icons.school_outlined),
                title: const Text('تطبيق الطالب (تجريبي)'),
                onTap: () {
                  close();
                  ref.read(roleProvider.notifier).set(UserRole.student);
                  context.go('/');
                },
              ),
            const Divider(height: 20),
            ListTile(
              leading: Icon(Icons.logout_rounded, color: scheme.error),
              title: Text(StaffMenuButton.signOutLabel, style: TextStyle(color: scheme.error, fontWeight: FontWeight.w600)),
              onTap: () {
                close();
                ref.read(sessionProvider.notifier).signOut();
              },
            ),
          ],
        ),
      ),
    );
  }
}
