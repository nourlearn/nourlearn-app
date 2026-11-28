import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/billing_state.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../domain/billing.dart';
import '../../widgets/noor_icon.dart';
import '../../widgets/progress.dart';
import '../../widgets/segmented.dart';
import 'billing_widgets.dart';

/// «اشتراكي»: active subscriptions, payment requests, codes and referrals.
class SubscriptionScreen extends ConsumerWidget {
  const SubscriptionScreen({super.key});

  static const demoApproveLabel = 'تجربة: الموافقة على طلبي (بدور الموظف)';

  /// Stable per student; the server will give both sides free days.
  static String referralCode(String userId) {
    final h = userId.codeUnits.fold<int>(7, (a, c) => (a * 31 + c) % 1679616);
    return 'NOOR-${h.toRadixString(36).toUpperCase().padLeft(4, '0')}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    final payments = ref.watch(paymentsEnabledProvider);
    final repo = ref.watch(billingRepositoryProvider);
    final userId = ref.watch(sessionProvider).user?.id ?? '';
    final now = DateTime.now();

    return Scaffold(
      body: SafeArea(
        child: ref.watch(billingProvider).when(
              loading: () => const AsyncStateView(),
              error: (e, _) => AsyncStateView(error: e),
              data: (billing) {
                final active = billing.active(now);
                final frozen = billing.subscriptions.where((s) => s.frozen).toList();
                final expired = billing.subscriptions.where((s) => !s.frozen && !s.isActive(now)).toList();
                return RefreshIndicator(
                  onRefresh: () => ref.read(billingProvider.notifier).refresh(),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                    children: [
                      const PageHeader(title: 'اشتراكي'),
                      const SizedBox(height: 16),
                      if (active.isEmpty && frozen.isEmpty)
                        Panel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('ليس لديك اشتراك فعّال', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 6),
                              Text(
                                billing.hasPending
                                    ? 'وصل طلبك ونحن نطابق التحويل. سيصلك إشعار عند تفعيله.'
                                    : 'الدروس المجانية متاحة. اشترك لتفتح البقية.',
                                style: TextStyle(fontSize: 14.5, height: 1.6, color: palette.muted),
                              ),
                            ],
                          ),
                        ),
                      for (final s in [...active, ...frozen])
                        Padding(padding: const EdgeInsets.only(bottom: 10), child: _SubscriptionCard(sub: s, now: now)),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          if (payments) ...[
                            Expanded(
                              child: FilledButton(onPressed: () => context.push('/plans'), child: const Text('اشتراك جديد')),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => context.push('/activate'),
                              child: const Text('كود المعهد'),
                            ),
                          ),
                        ],
                      ),
                      if (repo.isDemo && billing.hasPending) ...[
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () => ref.read(billingProvider.notifier).demoApproveMine(),
                          child: const Text(demoApproveLabel),
                        ),
                      ],
                      if (billing.payments.isNotEmpty) ...[
                        const SectionLabel('طلبات الدفع'),
                        for (final p in billing.payments)
                          Padding(padding: const EdgeInsets.only(bottom: 10), child: PaymentTile(payment: p)),
                      ],
                      if (expired.isNotEmpty) ...[
                        const SectionLabel('اشتراكات منتهية'),
                        for (final s in expired)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(
                              '${s.label} · انتهى ${shortDate(s.endsAt)}',
                              style: TextStyle(fontSize: 14, color: palette.muted),
                            ),
                          ),
                        Text(
                          'ملاحظاتك ونتائجك محفوظة، وتعود عند التجديد.',
                          style: TextStyle(fontSize: 13, color: palette.muted),
                        ),
                      ],
                      const SectionLabel('ادعُ صديقك'),
                      Panel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'عندما يشترك صديقك بكودك، يحصل كلاكما على أيام مجانية.',
                              style: TextStyle(fontSize: 14.5, height: 1.6, color: palette.muted),
                            ),
                            const SizedBox(height: 10),
                            CopyRow(label: 'كودك', value: referralCode(userId)),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
      ),
    );
  }
}

class _SubscriptionCard extends StatelessWidget {
  const _SubscriptionCard({required this.sub, required this.now});

  final Subscription sub;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final total = sub.endsAt.difference(sub.startsAt).inDays;
    final left = sub.daysLeft(now);
    return Panel(
      highlight: !sub.frozen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              NoorIcon(NoorIcons.check, size: 20, color: palette.accentText),
              const SizedBox(width: 8),
              Expanded(child: Text(sub.label, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700))),
              Tag(sub.frozen ? 'مجمّد' : sub.source.label),
            ],
          ),
          const SizedBox(height: 12),
          NoorProgressBar(value: total == 0 ? 0 : left / total),
          const SizedBox(height: 8),
          Text(
            sub.frozen ? 'مجمّد بطلب من الإدارة، والأيام المتبقية محفوظة.' : 'متبقٍّ $left يوماً · حتى ${shortDate(sub.endsAt)}',
            style: TextStyle(fontSize: 13.5, color: palette.muted),
          ),
        ],
      ),
    );
  }
}

/// One payment request with its status; also used by the staff screens.
class PaymentTile extends StatelessWidget {
  const PaymentTile({super.key, required this.payment, this.showStudent = false, this.actions});

  final PaymentRequest payment;
  final bool showStudent;
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final p = payment;
    final color = statusColor(context, p.status);
    TextStyle small() => TextStyle(fontSize: 13.5, color: palette.muted, height: 1.6);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  showStudent ? p.studentName : formatSyp(p.amountSyp),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              Tag(p.status.label, color: color),
            ],
          ),
          const SizedBox(height: 6),
          Text(p.choice.label, style: const TextStyle(fontSize: 14, height: 1.5)),
          if (showStudent) Text(formatSyp(p.amountSyp), style: small()),
          Text('${p.method.label} · عملية ${p.transactionNo}', style: small()),
          Text(
            'من ${p.senderPhone} · ${shortDate(p.createdAt)}${p.promoCode == null ? '' : ' · كود ${p.promoCode}'}',
            style: small(),
            textDirection: TextDirection.rtl,
          ),
          if (p.rejectReason != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('السبب: ${p.rejectReason}', style: TextStyle(fontSize: 13.5, color: color)),
            ),
          if (actions != null) ...[const SizedBox(height: 12), actions!],
        ],
      ),
    );
  }
}
