import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/billing_state.dart';
import '../../app/session.dart';
import '../../app/studio_state.dart';
import '../../app/theme.dart';
import '../../app/theme_mode.dart';
import '../../core/syrian_phone.dart';
import '../../domain/studio.dart';
import '../../widgets/noor_icon.dart';

class AccountTab extends ConsumerWidget {
  const AccountTab({super.key});

  static const signOutLabel = 'تسجيل الخروج';
  static const libraryLabel = 'مفضّلتي وملاحظاتي';
  static const settingsLabel = 'الإعدادات';
  static const studioLabel = 'لوحة الأستاذ';
  static const adminLabel = 'لوحة الإدارة';
  static const directorLabel = 'شاشة مدير المعهد';

  /// Team entry points: by role, or all of them in the demo.
  static List<(UserRole, String, String)> teamRows(WidgetRef ref) {
    final demo = ref.watch(billingRepositoryProvider).isDemo;
    final role = ref.watch(roleProvider);
    return [
      if (demo || role == UserRole.teacher || role == UserRole.admin) (UserRole.teacher, studioLabel, '/studio'),
      if (demo || role == UserRole.admin) (UserRole.admin, adminLabel, '/admin'),
      if (demo || role == UserRole.director || role == UserRole.admin) (UserRole.director, directorLabel, '/director'),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final profile = session.profile;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = NoorPalette.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Widget row(NoorIcons icon, String title, String? value, {VoidCallback? onTap}) => ListTile(
          onTap: onTap,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: scheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(12)),
            alignment: Alignment.center,
            child: NoorIcon(icon, size: 21),
          ),
          title: Text(title, style: const TextStyle(fontSize: 15.5)),
          trailing: value == null
              ? null
              : Text(value, style: TextStyle(fontSize: 14, color: palette.muted)),
        );

    final first = profile?.firstName ?? '';
    final demoRoles = ref.watch(billingRepositoryProvider).isDemo;
    final billing = ref.watch(billingProvider).value;
    final activeCount = billing?.active(DateTime.now()).length ?? 0;
    final subscriptionValue = activeCount > 0
        ? 'فعّال'
        : (billing?.hasPending ?? false)
            ? 'بانتظار التفعيل'
            : 'غير مشترك';
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        const Text('حسابي', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        const SizedBox(height: 18),
        Row(
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: scheme.surfaceContainerHigh,
                border: Border.all(color: scheme.primary, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Text(
                first.isEmpty ? '؟' : first.characters.first,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: palette.accentText),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(profile?.fullName ?? '', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  if ((profile?.phone ?? session.user?.phone) != null)
                    Text(
                      SyrianPhone.display(profile?.phone ?? session.user!.phone!),
                      textDirection: TextDirection.ltr,
                      style: TextStyle(fontSize: 14, color: palette.muted),
                    ),
                  if (session.user?.email != null)
                    Text(
                      session.user!.email!,
                      textDirection: TextDirection.ltr,
                      style: TextStyle(fontSize: 13, color: palette.muted),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Material(
          color: scheme.surfaceContainer,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: palette.border),
          ),
          child: Column(
            children: [
              row(NoorIcons.wallet, 'اشتراكي', subscriptionValue, onTap: () => context.push('/subscription')),
              Divider(indent: 14, endIndent: 14, color: palette.border),
              row(NoorIcons.star, libraryLabel, null, onTap: () => context.push('/library')),
              Divider(indent: 14, endIndent: 14, color: palette.border),
              row(NoorIcons.target, 'حاسبة المعدّل والتخصصات', null, onTap: () => context.push('/calculator')),
              Divider(indent: 14, endIndent: 14, color: palette.border),
              row(NoorIcons.help, 'الدعم والأسئلة الشائعة', null, onTap: () => context.push('/support')),
              Divider(indent: 14, endIndent: 14, color: palette.border),
              row(NoorIcons.theme, settingsLabel, null, onTap: () => context.push('/settings')),
              Divider(indent: 14, endIndent: 14, color: palette.border),
              row(NoorIcons.mapPin, 'المحافظة', profile?.governorate),
              Divider(indent: 14, endIndent: 14, color: palette.border),
              row(NoorIcons.target, 'التخصص الهدف', profile?.targetSpecialization),
              Divider(indent: 14, endIndent: 14, color: palette.border),
              row(
                NoorIcons.parent,
                'رقم ولي الأمر',
                profile == null ? null : SyrianPhone.display(profile.parentPhone),
              ),
              Divider(indent: 14, endIndent: 14, color: palette.border),
              row(
                NoorIcons.theme,
                isDark ? 'الوضع الفاتح' : 'الوضع الرمادي',
                null,
                onTap: () => ref.read(themeModeProvider.notifier).toggle(theme.brightness),
              ),
            ],
          ),
        ),
        if (teamRows(ref).isNotEmpty) ...[
          const SizedBox(height: 18),
          Text(
            ref.watch(billingRepositoryProvider).isDemo ? 'واجهات الفريق (تجربة)' : 'واجهات الفريق',
            style: TextStyle(fontSize: 14, color: palette.muted),
          ),
          const SizedBox(height: 8),
          Material(
            color: scheme.surfaceContainer,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: palette.border),
            ),
            child: Column(
              children: [
                for (final (role, title, location) in teamRows(ref))
                  row(
                    switch (role) {
                      UserRole.admin => NoorIcons.target,
                      UserRole.director => NoorIcons.calendar,
                      _ => NoorIcons.books,
                    },
                    title,
                    null,
                    onTap: () {
                      // Demo only: become that role (an admin keeps admin rights).
                      if (demoRoles && ref.read(roleProvider) != UserRole.admin) ref.read(roleProvider.notifier).set(role);
                      context.push(location);
                    },
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        TextButton.icon(
          onPressed: () => ref.read(sessionProvider.notifier).signOut(),
          style: TextButton.styleFrom(
            foregroundColor: scheme.error,
            alignment: AlignmentDirectional.centerStart,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
          icon: NoorIcon(NoorIcons.logout, size: 20, color: scheme.error),
          label: const Text(signOutLabel, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}
