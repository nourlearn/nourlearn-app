import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/studio_state.dart';
import '../../app/theme.dart';
import '../../domain/billing.dart';
import '../../widgets/progress.dart';
import '../billing/billing_widgets.dart';
import '../studio/studio_screen.dart';
import 'staff_shell.dart';

/// Guide section 3: the institute director sees reports and income only.
class DirectorScreen extends ConsumerWidget {
  const DirectorScreen({super.key});

  static const title = 'تقارير المعهد';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    final now = DateTime.now();
    final payments = ref.watch(allPaymentsProvider).value ?? const <PaymentRequest>[];
    final subs = ref.watch(allSubscriptionsProvider).value ?? const <Subscription>[];
    final approved = payments.where((p) => p.status == PaymentStatus.approved).toList();
    final thisMonth = approved.where((p) => p.createdAt.year == now.year && p.createdAt.month == now.month);
    final income = thisMonth.fold<int>(0, (a, p) => a + p.amountSyp);
    final active = subs.where((s) => s.isActive(now)).toList();
    final premium = active.where((s) => s.tier == PlanTier.premium).length;
    final bundles = active.where((s) => s.subjectIds.isEmpty).length;
    final institute = active.where((s) => s.source == GrantSource.institute).length;

    Widget split(String title, int part, int whole, String partLabel, String restLabel) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              NoorProgressBar(value: whole == 0 ? 0 : part / whole, height: 8),
              const SizedBox(height: 4),
              Text('$partLabel: $part · $restLabel: ${whole - part}', style: TextStyle(fontSize: 13, color: palette.muted)),
            ],
          ),
        );

    return StaffShell(
      groups: const [StaffGroup('التقارير', Icons.insights_rounded, [DirectorScreen.title])],
      icons: const {DirectorScreen.title: Icons.insights_rounded},
      current: DirectorScreen.title,
      onOpen: (_) {},
      body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('للاطلاع فقط: الدخل والاشتراكات.', style: TextStyle(fontSize: 14.5, color: palette.muted)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: StatTile(value: formatSyp(income), label: 'دخل هذا الشهر')),
                const SizedBox(width: 10),
                Expanded(child: StatTile(value: '${thisMonth.length}', label: 'دفعة مفعّلة هذا الشهر')),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: StatTile(value: '${active.length}', label: 'اشتراك فعّال')),
                const SizedBox(width: 10),
                Expanded(child: StatTile(value: '$institute', label: 'طالب معهد مفعّل')),
              ],
            ),
            const SectionLabel('توزيع الاشتراكات'),
            split('الباقة', premium, active.length, 'مميّزة', 'عادية'),
            split('النوع', bundles, active.length, 'كل المواد', 'مادة واحدة'),
            const SectionLabel('آخر الدفعات المفعّلة'),
            if (approved.isEmpty) Text('لا توجد دفعات مفعّلة بعد.', style: TextStyle(color: palette.muted)),
            for (final p in approved.take(8))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(child: Text('${p.studentName} · ${p.choice.label}', style: const TextStyle(fontSize: 14))),
                    Text(formatSyp(p.amountSyp), style: TextStyle(fontSize: 13.5, color: palette.accentText)),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            Text(
              'تُحسب حصة المعهد من كل اشتراك هنا بعد أن يتفق الشركاء على النسب.',
              style: TextStyle(fontSize: 12.5, color: palette.muted),
            ),
          ],
        ),
    );
  }
}
