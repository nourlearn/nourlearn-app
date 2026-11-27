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
import '../../widgets/brand_mark.dart';
import '../../widgets/noor_fields.dart';
import '../../widgets/noor_icon.dart';
import '../../widgets/segmented.dart';
import '../billing/billing_widgets.dart';
import '../billing/subscription_screen.dart';
import '../studio/studio_screen.dart';
import '../support/support_screens.dart';
import 'admin_exams.dart';
import 'admin_overview.dart';
import 'admin_team.dart';
import 'staff_menu.dart';

/// Guide section 12, administration: activation requests, content approval,
/// students' subscriptions, codes, prices, announcements and reports.
class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});

  /// The dashboard's sections (guide v1.10), grouped in [groups].
  static const tabs = [
    'نظرة عامة',
    'الطلاب',
    'الدفعات',
    'الاشتراكات',
    'الأكواد',
    'الأسعار والنسب',
    'المحتوى',
    'الامتحان الشامل',
    'المفاضلة',
    'الإعلانات',
    'الدعم',
    'الفريق',
    'السجل',
  ];

  static const groups = <(String, List<String>)>[
    ('', ['نظرة عامة']),
    ('الطلاب والمال', ['الطلاب', 'الدفعات', 'الاشتراكات', 'الأكواد', 'الأسعار والنسب']),
    ('التعليم', ['المحتوى', 'الامتحان الشامل', 'المفاضلة']),
    ('التواصل', ['الإعلانات', 'الدعم']),
    ('الإدارة', ['الفريق', 'السجل']),
  ];

  static const icons = <String, IconData>{
    'نظرة عامة': Icons.space_dashboard_rounded,
    'الطلاب': Icons.groups_rounded,
    'الدفعات': Icons.account_balance_wallet_rounded,
    'الاشتراكات': Icons.card_membership_rounded,
    'الأكواد': Icons.qr_code_2_rounded,
    'الأسعار والنسب': Icons.sell_rounded,
    'المحتوى': Icons.video_library_rounded,
    'الامتحان الشامل': Icons.assignment_rounded,
    'المفاضلة': Icons.leaderboard_rounded,
    'الإعلانات': Icons.campaign_rounded,
    'الدعم': Icons.support_agent_rounded,
    'الفريق': Icons.badge_rounded,
    'السجل': Icons.history_rounded,
  };

  /// The employee registers students and follows up their problems, nothing
  /// else (guide v1.13).
  static const employeeTabs = ['الطلاب', 'الدفعات', 'الاشتراكات', 'الأكواد', 'الدعم'];

  /// Computers and the web get a side bar from this width.
  static const wideFrom = 900.0;

  static const approveLabel = 'فعّل';
  static const publishLabel = 'وافق وانشر';

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  String? _picked;
  String _tab = AdminScreen.tabs.first;

  void _open(String tab) => setState(() => _picked = tab);

  Widget _body() => switch (_tab) {
        'الطلاب' => const AdminStudentsTab(),
        'الدفعات' => const _PaymentsTab(),
        'الاشتراكات' => const _SubscriptionsTab(),
        'الأكواد' => const _CodesTab(),
        'الأسعار والنسب' => const _PricesTab(),
        'المحتوى' => const _ContentTab(),
        'الامتحان الشامل' => const AdminExamsTab(),
        'المفاضلة' => const CutoffsTab(),
        'الإعلانات' => const _AnnouncementsTab(),
        'الدعم' => const _SupportTab(),
        'الفريق' => ref.watch(isDemoProvider) ? const TeamTab() : const LiveTeamTab(),
        'السجل' => const AuditTab(),
        _ => AdminOverview(onOpen: _open),
      };

  @override
  Widget build(BuildContext context) {
    final employee = ref.watch(roleProvider) == UserRole.employee;
    final tabs = employee ? AdminScreen.employeeTabs : AdminScreen.tabs;
    _tab = _picked != null && tabs.contains(_picked) ? _picked! : tabs.first;
    final groups = [
      for (final (g, items) in AdminScreen.groups)
        if (items.any(tabs.contains)) (g, [for (final t in items) if (tabs.contains(t)) t]),
    ];
    // Red counters next to the sections that are waiting for the admin.
    final badges = <String, int>{
      'الدفعات': (ref.watch(pendingPaymentsProvider).value ?? const []).length,
      if (!employee) 'المحتوى': (ref.watch(pendingSubmissionsProvider).value ?? const []).length,
      'الدعم': (ref.watch(allTicketsProvider).value ?? const []).where((t) => !t.closed).length,
    };
    final wide = MediaQuery.sizeOf(context).width >= AdminScreen.wideFrom;
    final header = PageHeader(
      title: employee ? 'لوحة الموظف' : 'لوحة الإدارة',
      subtitle: _tab == tabs.first ? null : _tab,
      trailing: const StaffMenu(),
    );
    if (wide) {
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              _AdminSideBar(current: _tab, badges: badges, onOpen: _open, groups: groups),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(28, 16, 28, 32),
                  children: [
                    header,
                    const SizedBox(height: 18),
                    Align(
                      alignment: AlignmentDirectional.topStart,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1200),
                        child: KeyedSubtree(key: ValueKey(_tab), child: _body()),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            header,
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final t in tabs)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8, top: 6),
                      child: Badge(
                        isLabelVisible: (badges[t] ?? 0) > 0,
                        label: Text('${badges[t] ?? 0}'),
                        child: ChoiceChip(
                          avatar: Icon(AdminScreen.icons[t], size: 18),
                          label: Text(t),
                          selected: t == _tab,
                          onSelected: (_) => _open(t),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            KeyedSubtree(key: ValueKey(_tab), child: _body()),
          ],
        ),
      ),
    );
  }
}

/// Computer navigation for the dashboard: the sections in groups, the
/// current one on a soft blue pill, and a counter on what is waiting.
class _AdminSideBar extends StatelessWidget {
  const _AdminSideBar({required this.current, required this.badges, required this.onOpen, required this.groups});

  final List<(String, List<String>)> groups;
  final String current;
  final Map<String, int> badges;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    return Container(
      width: 250,
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        border: BorderDirectional(end: BorderSide(color: palette.border)),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 22, 14, 22),
        children: [
          const Padding(padding: EdgeInsetsDirectional.only(start: 6), child: BrandMark(size: 36)),
          const SizedBox(height: 18),
          for (final (group, items) in groups) ...[
            if (group.isNotEmpty)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(10, 16, 10, 6),
                child: Text(group, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: palette.muted)),
              ),
            for (final t in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Material(
                  color: t == current ? NoorColors.blue.withValues(alpha: 0.16) : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => onOpen(t),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      child: Row(
                        children: [
                          Icon(AdminScreen.icons[t], size: 20, color: t == current ? palette.accentText : palette.muted),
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

  /// Whole numbers (guide v1.13): limits, discounts and shares.
  static const _intFields = [
    ('q-standard', 'أسئلة المدرس الذكي باليوم · عادية'),
    ('q-premium', 'أسئلة المدرس الذكي باليوم · مميّزة'),
    ('ph-standard', 'صور المسائل باليوم · عادية'),
    ('ph-premium', 'صور المسائل باليوم · مميّزة'),
    ('d-quarter', 'خصم ٣ أشهر (٪)'),
    ('d-season', 'خصم لآخر السنة (٪)'),
    ('share-teacher', 'نسبة الأستاذ من اشتراك مادته (٪)'),
    ('share-institute', 'نسبة المعهد من الدخل (٪)'),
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
    final ints = {
      'q-standard': p.tutorQuestionsOf(PlanTier.standard),
      'q-premium': p.tutorQuestionsOf(PlanTier.premium),
      'ph-standard': p.photosOf(PlanTier.standard),
      'ph-premium': p.photosOf(PlanTier.premium),
      'd-quarter': p.discountOf(PlanPeriod.quarter),
      'd-season': p.discountOf(PlanPeriod.season),
      'share-teacher': p.teacherShare,
      'share-institute': p.instituteShare,
    };
    for (final (key, _) in _intFields) {
      _c[key] = TextEditingController(text: '${ints[key]}');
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
    final n = <String, int>{};
    for (final (key, label) in _intFields) {
      final v = int.tryParse(normalizeDigits(_c[key]!.text.trim()));
      if (v == null || v < 0) {
        setState(() => _error = '«$label» لازم يكون رقم صحيح');
        return;
      }
      n[key] = v;
    }
    if (n['d-quarter']! > 90 || n['d-season']! > 90) {
      setState(() => _error = 'الخصم ما بيصير أكتر من 90٪');
      return;
    }
    if (n['share-teacher']! + n['share-institute']! > 100) {
      setState(() => _error = 'نسبة الأستاذ والمعهد مع بعض ما لازم تزيد عن 100٪');
      return;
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
            tutorQuestions: {PlanTier.standard: n['q-standard']!, PlanTier.premium: n['q-premium']!},
            photos: {PlanTier.standard: n['ph-standard']!, PlanTier.premium: n['ph-premium']!},
            discounts: {PlanPeriod.month: 0, PlanPeriod.quarter: n['d-quarter']!, PlanPeriod.season: n['d-season']!},
            teacherShare: n['share-teacher'],
            instituteShare: n['share-institute'],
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
                const SectionLabel('الحدود والخصومات والنسب'),
                Text(
                  'نسبة المنصة بتنحسب لحالها: ${100 - (int.tryParse(normalizeDigits(_c['share-teacher']?.text ?? '')) ?? prices.teacherShare) - (int.tryParse(normalizeDigits(_c['share-institute']?.text ?? '')) ?? prices.instituteShare)}٪.',
                  style: TextStyle(fontSize: 14, height: 1.6, color: palette.muted),
                ),
                for (final (key, label) in _intFields) ...[
                  const SizedBox(height: 10),
                  NoorTextField(
                    label: label,
                    controller: _c[key],
                    keyboardType: TextInputType.number,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.right,
                    onChanged: key.startsWith('share') ? (_) => setState(() {}) : null,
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
                FilledButton(onPressed: _saving ? null : () => _save(prices), child: const Text('احفظ الأسعار والنسب')),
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
