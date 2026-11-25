import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/backend.dart';
import '../../app/billing_state.dart';
import '../../app/learning.dart';
import '../../app/studio_state.dart';
import '../../app/support_state.dart';
import '../../app/team_state.dart';
import '../../app/theme.dart';
import '../../core/digits.dart';
import '../../domain/billing.dart';
import '../../domain/content.dart';
import '../../domain/studio.dart';
import '../../widgets/noor_fields.dart';
import '../../widgets/noor_icon.dart';
import '../../widgets/segmented.dart';
import '../billing/billing_widgets.dart';
import '../billing/subscription_screen.dart';
import '../studio/studio_screen.dart';
import '../support/support_screens.dart';
import 'admin_exams.dart';
import 'admin_team.dart';
import 'staff_menu.dart';

/// Guide section 12, administration: activation requests, content approval,
/// students' subscriptions, codes, prices, announcements and reports.
class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});

  static const tabs = ['نظرة عامة', 'الدفعات', 'المحتوى', 'الأكواد', 'الأسعار', 'الاشتراكات', 'الإعلانات', 'الامتحان الشامل', 'المفاضلة', 'الدعم', 'الفريق', 'السجل'];
  static const approveLabel = 'فعّل';
  static const publishLabel = 'وافق وانشر';

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            const PageHeader(title: 'لوحة الإدارة', trailing: StaffMenu()),
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < AdminScreen.tabs.length; i++)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(AdminScreen.tabs[i]),
                        selected: i == _tab,
                        onSelected: (_) => setState(() => _tab = i),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            switch (_tab) {
              0 => _Overview(onOpen: (i) => setState(() => _tab = i)),
              1 => const _PaymentsTab(),
              2 => const _ContentTab(),
              3 => const _CodesTab(),
              4 => const _PricesTab(),
              5 => const _SubscriptionsTab(),
              6 => const _AnnouncementsTab(),
              7 => const AdminExamsTab(),
              8 => const CutoffsTab(),
              9 => const _SupportTab(),
              10 => ref.watch(isDemoProvider) ? const TeamTab() : const LiveTeamTab(),
              _ => const AuditTab(),
            },
          ],
        ),
      ),
    );
  }
}

Future<String?> _askReason(BuildContext context, {required String title, required List<String> choices}) {
  final other = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final c in choices)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: OutlinedButton(onPressed: () => Navigator.pop(context, c), child: Text(c)),
              ),
            TextField(controller: other, decoration: const InputDecoration(hintText: 'سبب تاني…')),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(
          onPressed: () => Navigator.pop(context, other.text.trim().isEmpty ? null : other.text.trim()),
          child: const Text('رفض'),
        ),
      ],
    ),
  );
}

Widget _approveRejectRow({required VoidCallback onReject, required VoidCallback onApprove, required String approveLabel}) => Row(
      children: [
        Expanded(child: OutlinedButton(onPressed: onReject, child: const Text('رفض'))),
        const SizedBox(width: 10),
        Expanded(child: FilledButton(onPressed: onApprove, child: Text(approveLabel))),
      ],
    );

Widget _empty(BuildContext context, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Text(text, textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: NoorPalette.of(context).muted)),
    );

// ───────────────────────────── Overview ─────────────────────────────

class _Overview extends ConsumerWidget {
  const _Overview({required this.onOpen});

  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    final now = DateTime.now();
    final pending = ref.watch(pendingPaymentsProvider).value ?? const <PaymentRequest>[];
    final content = ref.watch(pendingSubmissionsProvider).value ?? const <Submission>[];
    final subs = ref.watch(allSubscriptionsProvider).value ?? const <Subscription>[];
    final payments = ref.watch(allPaymentsProvider).value ?? const <PaymentRequest>[];
    final income = payments
        .where((p) => p.status == PaymentStatus.approved && p.createdAt.year == now.year && p.createdAt.month == now.month)
        .fold<int>(0, (a, p) => a + p.amountSyp);
    Widget tile(String value, String label, int tab) => Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => onOpen(tab),
            child: StatTile(value: value, label: label),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [tile('${pending.length}', 'طلب دفع بانتظارك', 1), const SizedBox(width: 10), tile('${content.length}', 'محتوى بانتظار الموافقة', 2)]),
        const SizedBox(height: 10),
        Row(
          children: [
            tile('${subs.where((s) => s.isActive(now)).length}', 'اشتراك فعّال', 5),
            const SizedBox(width: 10),
            tile(formatSyp(income), 'دخل هالشهر', 1),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          'نسب التوزيع (الأستاذ / المنصة / المعهد) بتنضبط من هون بعد ما يتفق الشركاء (البند ١ من القرارات المفتوحة).',
          style: TextStyle(fontSize: 13, height: 1.6, color: palette.muted),
        ),
      ],
    );
  }
}

// ───────────────────────────── Payments ─────────────────────────────

class _PaymentsTab extends ConsumerWidget {
  const _PaymentsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(billingRepositoryProvider);
    final all = ref.watch(allPaymentsProvider).value ?? const <PaymentRequest>[];
    final done = all.where((p) => p.status != PaymentStatus.pending).take(10).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ref.watch(pendingPaymentsProvider).when(
              loading: () => const AsyncStateView(),
              error: (e, _) => AsyncStateView(error: e),
              data: (pending) => pending.isEmpty
                  ? _empty(context, 'ما في طلبات دفع بانتظار التفعيل.')
                  : Column(
                      children: [
                        for (final p in pending)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: PaymentTile(
                              payment: p,
                              showStudent: true,
                              actions: _approveRejectRow(
                                approveLabel: AdminScreen.approveLabel,
                                onApprove: () async {
                                  await repo.approvePayment(p.id);
                                  ref.read(auditProvider.notifier).add('فعّل دفعة', '${p.studentName} · ${formatSyp(p.amountSyp)}');
                                  ref.refreshBilling();
                                },
                                onReject: () async {
                                  final reason = await _askReason(
                                    context,
                                    title: 'ليش مرفوض؟',
                                    choices: const ['ما لقينا التحويل', 'المبلغ ناقص', 'الرقم مو نفس الرقم اللي حوّل'],
                                  );
                                  if (reason == null) return;
                                  await repo.rejectPayment(p.id, reason);
                                  ref.read(auditProvider.notifier).add('رفض دفعة', '${p.studentName} · $reason');
                                  ref.refreshBilling();
                                },
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
        if (done.isNotEmpty) ...[
          const SectionLabel('آخر العمليات'),
          for (final p in done) Padding(padding: const EdgeInsets.only(bottom: 10), child: PaymentTile(payment: p, showStudent: true)),
        ],
      ],
    );
  }
}

// ───────────────────────────── Content ─────────────────────────────

class _ContentTab extends ConsumerWidget {
  const _ContentTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(studioRepositoryProvider);
    return ref.watch(pendingSubmissionsProvider).when(
          loading: () => const AsyncStateView(),
          error: (e, _) => AsyncStateView(error: e),
          data: (pending) => pending.isEmpty
              ? _empty(context, 'ما في محتوى بانتظار الموافقة.')
              : Column(
                  children: [
                    for (final s in pending)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: SubmissionTile(
                          submission: s,
                          showAuthor: true,
                          actions: _approveRejectRow(
                            approveLabel: AdminScreen.publishLabel,
                            onApprove: () async {
                              await repo.review(s.id, approve: true);
                              ref.read(auditProvider.notifier).add('نشر ${s.kind.label}', '${s.authorName} · ${s.title}');
                              ref.refreshPublishedContent();
                            },
                            onReject: () async {
                              final note = await _askReason(
                                context,
                                title: 'ملاحظة للأستاذ',
                                choices: const ['الفيديو مو واضح', 'في غلط بالسؤال أو الجواب', 'مكرر'],
                              );
                              if (note == null) return;
                              await repo.review(s.id, approve: false, note: note);
                              ref.read(auditProvider.notifier).add('رفض ${s.kind.label}', '${s.title} · $note');
                              ref.refreshPublishedContent();
                            },
                          ),
                        ),
                      ),
                  ],
                ),
        );
  }
}

// ───────────────────────────── Codes ─────────────────────────────

class _CodesTab extends ConsumerStatefulWidget {
  const _CodesTab();

  @override
  ConsumerState<_CodesTab> createState() => _CodesTabState();
}

class _CodesTabState extends ConsumerState<_CodesTab> {
  static const _months = [1, 3, 7];
  static const _counts = [1, 5, 10, 20];
  String _trackId = 'intensive';
  int _monthsIndex = 1;
  int _countIndex = 1;
  PlanTier _tier = PlanTier.standard;
  final _note = TextEditingController(text: 'طلاب المعهد');
  bool _busy = false;
  List<ActivationCode> _made = const [];

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    setState(() => _busy = true);
    final made = await ref.read(billingRepositoryProvider).generateCodes(
          trackId: _trackId,
          months: _months[_monthsIndex],
          tier: _tier,
          count: _counts[_countIndex],
          note: _note.text.trim().isEmpty ? null : _note.text.trim(),
        );
    ref.invalidate(codesProvider);
    ref.read(auditProvider.notifier).add('ولّد أكواد', '${made.length} أكواد · ${_months[_monthsIndex]} أشهر');
    if (mounted) {
      setState(() {
        _made = made;
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final tracks = ref.watch(tracksProvider).value ?? const <Track>[];
    final titles = {for (final t in tracks) t.id: t.title};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('كل كود بيفعّل اشتراك لطالب واحد ومرة وحدة.', style: TextStyle(fontSize: 14, color: palette.muted)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in tracks)
              ChoiceChip(label: Text(t.title), selected: t.id == _trackId, onSelected: (_) => setState(() => _trackId = t.id)),
          ],
        ),
        const SizedBox(height: 12),
        NoorSegmented(
          items: const [SegmentItem('شهر'), SegmentItem('٣ أشهر'), SegmentItem('لآخر السنة')],
          index: _monthsIndex,
          onChanged: (i) => setState(() => _monthsIndex = i),
        ),
        const SizedBox(height: 10),
        NoorSegmented(
          items: [for (final t in PlanTier.values) SegmentItem(t.label)],
          index: _tier.index,
          onChanged: (i) => setState(() => _tier = PlanTier.values[i]),
        ),
        const SizedBox(height: 10),
        NoorSegmented(
          items: [for (final c in _counts) SegmentItem('$c أكواد')],
          index: _countIndex,
          onChanged: (i) => setState(() => _countIndex = i),
        ),
        const SizedBox(height: 10),
        NoorTextField(label: 'ملاحظة', controller: _note, hint: 'مثلاً: شعبة الأحد'),
        const SizedBox(height: 12),
        FilledButton(onPressed: _busy ? null : _generate, child: const Text('ولّد الأكواد')),
        if (_made.isNotEmpty) ...[
          const SectionLabel('الأكواد الجديدة'),
          Panel(
            highlight: true,
            child: Column(children: [for (final c in _made) CopyRow(label: titles[c.trackId] ?? c.trackId, value: c.code)]),
          ),
        ],
        const SectionLabel('كل الأكواد'),
        ref.watch(codesProvider).when(
              loading: () => const AsyncStateView(),
              error: (e, _) => AsyncStateView(error: e),
              data: (codes) => Column(
                children: [
                  for (final c in codes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(c.code, textDirection: TextDirection.ltr, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          const SizedBox(width: 10),
                          Text('${titles[c.trackId] ?? c.trackId} · ${c.months} أشهر', style: TextStyle(fontSize: 13, color: palette.muted)),
                          const SizedBox(width: 8),
                          Tag(c.used ? 'مستعمل' : 'متاح', color: c.used ? palette.muted : null),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        const SizedBox(height: 10),
        const _PromosSection(),
      ],
    );
  }
}

/// Discount codes: a name, a percent, and optionally a last day.
class _PromosSection extends ConsumerStatefulWidget {
  const _PromosSection();

  @override
  ConsumerState<_PromosSection> createState() => _PromosSectionState();
}

class _PromosSectionState extends ConsumerState<_PromosSection> {
  static const _percents = [5, 10, 15, 20, 25, 30];
  static const _lengths = [(7, 'أسبوع'), (30, 'شهر'), (0, 'بلا نهاية')];
  final _code = TextEditingController();
  int _percentIndex = 1;
  int _lengthIndex = 1;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _save(PromoCode promo, String action) async {
    setState(() => _busy = true);
    try {
      await ref.read(billingRepositoryProvider).savePromo(promo);
      ref.invalidate(promosProvider);
      ref.read(auditProvider.notifier).add(action, '${promo.code} · ${promo.percent}%');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _create() async {
    final code = _code.text.trim().toUpperCase().replaceAll(' ', '');
    if (!RegExp(r'^[A-Z0-9-]{3,20}$').hasMatch(code)) {
      setState(() => _error = 'الكود من ٣ لـ ٢٠ خانة: أحرف إنكليزية وأرقام بس');
      return;
    }
    setState(() => _error = null);
    final days = _lengths[_lengthIndex].$1;
    await _save(
      PromoCode(
        code: code,
        percent: _percents[_percentIndex],
        until: days == 0 ? null : DateTime.now().add(Duration(days: days)),
      ),
      'عمل كود خصم',
    );
    _code.clear();
  }

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final now = DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('أكواد الخصم'),
        Text('الطالب بيكتبه وقت الدفع وبينزل السعر. أعلى خصم ٥٠٪.', style: TextStyle(fontSize: 14, color: palette.muted)),
        const SizedBox(height: 10),
        NoorTextField(
          label: 'الكود',
          controller: _code,
          hint: 'مثلاً: NOOR10',
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.right,
          errorText: _error,
        ),
        const SizedBox(height: 10),
        NoorSegmented(
          items: [for (final p in _percents) SegmentItem('$p٪')],
          index: _percentIndex,
          onChanged: (i) => setState(() => _percentIndex = i),
        ),
        const SizedBox(height: 10),
        NoorSegmented(
          items: [for (final l in _lengths) SegmentItem(l.$2)],
          index: _lengthIndex,
          onChanged: (i) => setState(() => _lengthIndex = i),
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: _busy ? null : _create, child: const Text('اعمل كود الخصم')),
        const SizedBox(height: 12),
        ref.watch(promosProvider).when(
              loading: () => const AsyncStateView(),
              error: (e, _) => AsyncStateView(error: e),
              data: (promos) => Column(
                children: [
                  for (final p in promos)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(p.code, textDirection: TextDirection.ltr, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '${p.percent}٪${p.until == null ? '' : ' · لـ ${shortDate(p.until!)}'}',
                            style: TextStyle(fontSize: 13, color: palette.muted),
                          ),
                          const SizedBox(width: 4),
                          Switch(
                            value: p.validAt(now),
                            onChanged: _busy || (p.until != null && !now.isBefore(p.until!))
                                ? null
                                : (v) => _save(
                                      PromoCode(code: p.code, percent: p.percent, active: v, until: p.until),
                                      v ? 'شغّل كود خصم' : 'وقّف كود خصم',
                                    ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
      ],
    );
  }
}

// ───────────────────────────── Prices ─────────────────────────────

class _PricesTab extends ConsumerStatefulWidget {
  const _PricesTab();

  @override
  ConsumerState<_PricesTab> createState() => _PricesTabState();
}

class _PricesTabState extends ConsumerState<_PricesTab> {
  final Map<String, TextEditingController> _c = {};
  bool _loaded = false;
  bool _saving = false;
  String? _error;

  static const _fields = [
    ('rate', 'سعر الصرف (ليرة جديدة للدولار)'),
    ('subject-standard', 'مادة · عادية (\$ بالشهر)'),
    ('subject-premium', 'مادة · مميّزة (\$ بالشهر)'),
    ('bundle-standard', 'باقة كاملة · عادية'),
    ('bundle-premium', 'باقة كاملة · مميّزة'),
    ('foundation-standard', 'التأسيس · عادية'),
    ('foundation-premium', 'التأسيس · مميّزة'),
  ];

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _num(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  void _fill(PriceList p) {
    String v(String key) => switch (key) {
          'rate' => _num(p.sypPerUsd),
          'subject-standard' => _num(p.subjectUsd[PlanTier.standard]!),
          'subject-premium' => _num(p.subjectUsd[PlanTier.premium]!),
          'bundle-standard' => _num(p.bundleUsd[PlanTier.standard]!),
          'bundle-premium' => _num(p.bundleUsd[PlanTier.premium]!),
          'foundation-standard' => _num(p.foundationBundleUsd[PlanTier.standard]!),
          _ => _num(p.foundationBundleUsd[PlanTier.premium]!),
        };
    for (final (key, _) in _fields) {
      _c[key] = TextEditingController(text: v(key));
    }
    for (final m in PaymentMethod.values) {
      _c['account-${m.name}'] = TextEditingController(text: p.accounts[m] ?? '');
    }
    _loaded = true;
  }

  Future<void> _save(PriceList current) async {
    final values = <String, double>{};
    for (final (key, _) in _fields) {
      final v = double.tryParse(normalizeDigits(_c[key]!.text.trim()));
      if (v == null || v <= 0) {
        setState(() => _error = 'كل الحقول لازم تكون أرقام أكبر من صفر');
        return;
      }
      values[key] = v;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    await ref.read(billingRepositoryProvider).updatePrices(
          current.copyWith(
            sypPerUsd: values['rate'],
            subjectUsd: {PlanTier.standard: values['subject-standard']!, PlanTier.premium: values['subject-premium']!},
            bundleUsd: {PlanTier.standard: values['bundle-standard']!, PlanTier.premium: values['bundle-premium']!},
            foundationBundleUsd: {
              PlanTier.standard: values['foundation-standard']!,
              PlanTier.premium: values['foundation-premium']!,
            },
            accounts: {
              for (final m in PaymentMethod.values)
                if (_c['account-${m.name}']!.text.trim().isNotEmpty) m: _c['account-${m.name}']!.text.trim(),
            },
          ),
        );
    ref.invalidate(pricesProvider);
    ref.read(auditProvider.notifier).add('عدّل الأسعار', 'سعر الصرف ${values['rate']}');
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('انحفظت الأسعار')));
  }

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    return ref.watch(pricesProvider).when(
          loading: () => const AsyncStateView(),
          error: (e, _) => AsyncStateView(error: e),
          data: (prices) {
            if (!_loaded) _fill(prices);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'الأسعار بالدولار، وبتنعرض للطالب بالليرة على سعر الصرف.'
                  '${prices.updatedAt == null ? '' : ' آخر تحديث: ${shortDate(prices.updatedAt!)}'}',
                  style: TextStyle(fontSize: 14, height: 1.6, color: palette.muted),
                ),
                for (final (key, label) in _fields) ...[
                  const SizedBox(height: 10),
                  NoorTextField(
                    label: label,
                    controller: _c[key],
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.right,
                  ),
                ],
                const SizedBox(height: 18),
                Text(
                  'حسابات الاستلام: بتنعرض للطالب لينسخها ويحوّل عليها.',
                  style: TextStyle(fontSize: 14, height: 1.6, color: palette.muted),
                ),
                for (final m in PaymentMethod.values) ...[
                  const SizedBox(height: 10),
                  NoorTextField(
                    label: 'حساب المنصة على ${m.label}',
                    controller: _c['account-${m.name}'],
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.right,
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
                const SizedBox(height: 14),
                FilledButton(onPressed: _saving ? null : () => _save(prices), child: const Text('احفظ الأسعار والحسابات')),
              ],
            );
          },
        );
  }
}

// ───────────────────────────── Subscriptions ─────────────────────────────

class _SubscriptionsTab extends ConsumerWidget {
  const _SubscriptionsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    final now = DateTime.now();
    final names = {
      for (final p in ref.watch(allPaymentsProvider).value ?? const <PaymentRequest>[]) p.userId: p.studentName,
    };
    return ref.watch(allSubscriptionsProvider).when(
          loading: () => const AsyncStateView(),
          error: (e, _) => AsyncStateView(error: e),
          data: (subs) => subs.isEmpty
              ? _empty(context, 'ما في اشتراكات.')
              : Column(
                  children: [
                    for (final s in subs)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Panel(
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(names[s.userId] ?? s.userId, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 2),
                                    Text(s.label, style: const TextStyle(fontSize: 13.5, height: 1.5)),
                                    Text(
                                      s.frozen
                                          ? 'مجمّد'
                                          : s.isActive(now)
                                              ? 'باقي ${s.daysLeft(now)} يوم · ${s.source.label}'
                                              : 'منتهي ${shortDate(s.endsAt)}',
                                      style: TextStyle(fontSize: 13, color: palette.muted),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                children: [
                                  Switch(
                                    value: s.frozen,
                                    onChanged: (v) async {
                                      await ref.read(billingRepositoryProvider).setFrozen(s.id, v);
                                      ref.read(auditProvider.notifier).add(v ? 'جمّد اشتراك' : 'فك تجميد', names[s.userId] ?? s.userId);
                                      ref.refreshBilling();
                                    },
                                  ),
                                  Text('تجميد', style: TextStyle(fontSize: 12, color: palette.muted)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    Text(
                      'نقل الجهاز والمنح بيجوا مع ربط الأجهزة بالسيرفر.',
                      style: TextStyle(fontSize: 13, color: palette.muted),
                    ),
                  ],
                ),
        );
  }
}

// ───────────────────────────── Announcements ─────────────────────────────

class _AnnouncementsTab extends ConsumerWidget {
  const _AnnouncementsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: () => context.push('/admin/announce'),
          icon: NoorIcon(NoorIcons.bell, size: 18, color: Theme.of(context).colorScheme.onPrimary),
          label: const Text('إعلان جديد'),
        ),
        const SectionLabel('المنشور'),
        ref.watch(announcementsProvider).when(
              loading: () => const AsyncStateView(),
              error: (e, _) => AsyncStateView(error: e),
              data: (list) => Column(
                children: [
                  for (final a in list)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Panel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(child: Text(a.title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700))),
                                Tag(a.target == null ? a.audience.label : '${a.audience.label}: ${a.target}'),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(a.body, style: const TextStyle(fontSize: 14, height: 1.6)),
                            const SizedBox(height: 4),
                            Text('${a.authorName} · ${shortDate(a.createdAt)}', style: TextStyle(fontSize: 12.5, color: palette.muted)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
      ],
    );
  }
}

// ───────────────────────────── Support ─────────────────────────────

class _SupportTab extends ConsumerWidget {
  const _SupportTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _ContactsEditor(),
        const SizedBox(height: 14),
        _tickets(context, ref),
      ],
    );
  }

  Widget _tickets(BuildContext context, WidgetRef ref) {
    return ref.watch(allTicketsProvider).when(
          loading: () => const AsyncStateView(),
          error: (e, _) => AsyncStateView(error: e),
          data: (tickets) => tickets.isEmpty
              ? _empty(context, 'ما في طلبات دعم.')
              : Column(
                  children: [
                    for (final t in tickets)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: TicketTile(
                          ticket: t,
                          showStudent: true,
                          actions: t.closed
                              ? null
                              : Align(
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: SizedBox(
                                    width: 130,
                                    child: FilledButton(
                                      onPressed: () async {
                                        final reply = await _askText(context, 'ردّك على ${t.studentName}');
                                        if (reply == null) return;
                                        await ref.read(supportRepositoryProvider).reply(t.id, reply);
                                        ref.read(auditProvider.notifier).add('رد على الدعم', '${t.studentName} · ${t.kind.label}');
                                        ref.invalidate(allTicketsProvider);
                                        ref.invalidate(myTicketsProvider);
                                      },
                                      child: const Text('رد'),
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

/// The WhatsApp and Telegram contacts shown on the students' support page.
class _ContactsEditor extends ConsumerStatefulWidget {
  const _ContactsEditor();

  @override
  ConsumerState<_ContactsEditor> createState() => _ContactsEditorState();
}

class _ContactsEditorState extends ConsumerState<_ContactsEditor> {
  static const _labels = ['واتساب', 'تلغرام'];
  final _c = {for (final l in _labels) l: TextEditingController()};
  bool _loaded = false;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final contacts = {
      for (final e in _c.entries)
        if (e.value.text.trim().isNotEmpty) e.key: e.value.text.trim(),
    };
    await ref.read(supportRepositoryProvider).updateContacts(contacts);
    ref.invalidate(supportContactsProvider);
    ref.read(auditProvider.notifier).add('عدّل أرقام التواصل', contacts.values.join(' · '));
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('انحفظت أرقام التواصل')));
  }

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final current = ref.watch(supportContactsProvider).value;
    if (!_loaded && current != null) {
      for (final l in _labels) {
        final match = current.entries.where((e) => e.key.startsWith(l));
        _c[l]!.text = match.isEmpty ? '' : match.first.value;
      }
      _loaded = true;
    }
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('أرقام التواصل اللي بتظهر للطلاب بصفحة الدعم.', style: TextStyle(fontSize: 14, color: palette.muted)),
          for (final l in _labels) ...[
            const SizedBox(height: 10),
            NoorTextField(label: l, controller: _c[l], textDirection: TextDirection.ltr, textAlign: TextAlign.right),
          ],
          const SizedBox(height: 12),
          OutlinedButton(onPressed: _saving ? null : _save, child: const Text('احفظ أرقام التواصل')),
        ],
      ),
    );
  }
}

Future<String?> _askText(BuildContext context, String title) {
  final c = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: TextField(controller: c, maxLines: 4, minLines: 2, autofocus: true),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(
          onPressed: () => Navigator.pop(context, c.text.trim().isEmpty ? null : c.text.trim()),
          child: const Text('ابعت'),
        ),
      ],
    ),
  );
}
