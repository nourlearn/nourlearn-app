import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/admin_state.dart';
import '../../app/device_state.dart';
import '../../app/session.dart';
import '../../app/studio_state.dart';
import '../../app/support_state.dart';
import '../../app/team_state.dart';
import '../../app/theme.dart';
import '../../data/auth/auth_repository.dart';
import '../../domain/billing.dart';
import '../../domain/devices.dart';
import '../../domain/studio.dart';
import '../../domain/support.dart';
import '../../domain/team.dart';
import '../billing/billing_widgets.dart';

/// The admin dashboard's first page (guide v1.10): the numbers that matter
/// at a glance, what needs the admin now, the income of the last months,
/// where the students are, the latest activity and shortcuts.
class AdminOverview extends ConsumerWidget {
  const AdminOverview({super.key, required this.onOpen});

  /// Opens another section of the dashboard by its name (AdminScreen.tabs).
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    final now = DateTime.now();
    final students = ref.watch(studentsProvider).value ?? const <StudentRow>[];
    final pending = ref.watch(pendingPaymentsProvider).value ?? const <PaymentRequest>[];
    final content = ref.watch(pendingSubmissionsProvider).value ?? const <Submission>[];
    final subs = ref.watch(allSubscriptionsProvider).value ?? const <Subscription>[];
    final payments = ref.watch(allPaymentsProvider).value ?? const <PaymentRequest>[];
    final tickets = ref.watch(allTicketsProvider).value ?? const <SupportTicket>[];
    final audit = ref.watch(auditProvider);
    final session = ref.watch(sessionProvider);
    final name = (session.user?.displayName ?? '').trim().split(RegExp(r'\s+')).first;

    final weekAgo = now.subtract(const Duration(days: 7));
    final newThisWeek = students.where((s) => s.joinedAt != null && s.joinedAt!.isAfter(weekAgo)).length;
    final active = subs.where((s) => s.isActive(now)).toList();
    final activeStudents = active.map((s) => s.userId).toSet().length;
    final endingSoon = active.where((s) => s.daysLeft(now) <= 7).length;
    final openTickets = tickets.where((t) => !t.closed).length;

    int incomeOf(int year, int month) => payments
        .where((p) => p.status == PaymentStatus.approved && p.createdAt.year == year && p.createdAt.month == month)
        .fold<int>(0, (a, p) => a + p.amountSyp);
    final months = [
      for (var i = 5; i >= 0; i--) DateTime(now.year, now.month - i),
    ];
    final income = [for (final m in months) incomeOf(m.year, m.month)];
    final thisMonth = income.last;
    final lastMonth = income[income.length - 2];
    final change = lastMonth == 0 ? null : ((thisMonth - lastMonth) * 100 / lastMonth).round();

    final hour = now.hour;
    final hello = hour < 12 ? 'صباح الخير' : 'مسا الخير';

    final kpis = [
      _KpiData('${students.length}', 'طالب مسجّل', Icons.groups_rounded, NoorColors.blue, 'الطلاب'),
      _KpiData('$newThisWeek', 'طالب جديد هالأسبوع', Icons.person_add_alt_1_rounded, NoorColors.mint, 'الطلاب'),
      _KpiData('$activeStudents', 'طالب مشترك حالياً', Icons.verified_rounded, NoorColors.violet, 'الاشتراكات'),
      _KpiData(
        formatSyp(thisMonth),
        'دخل هالشهر',
        Icons.payments_rounded,
        NoorColors.sun,
        'الدفعات',
        note: change == null ? null : '${change >= 0 ? '▲' : '▼'} ${change.abs()}% عن الشهر الماضي',
        noteGood: change == null ? null : change >= 0,
      ),
      _KpiData('${pending.length}', 'طلب دفع بانتظارك', Icons.hourglass_top_rounded, NoorColors.orange, 'الدفعات',
          alert: pending.isNotEmpty),
      _KpiData('${content.length}', 'محتوى بانتظار الموافقة', Icons.fact_check_rounded, NoorColors.sky, 'المحتوى',
          alert: content.isNotEmpty),
      _KpiData('$openTickets', 'رسالة دعم مفتوحة', Icons.support_agent_rounded, NoorColors.red, 'الدعم',
          alert: openTickets > 0),
      _KpiData('$endingSoon', 'اشتراك بيخلص خلال ٧ أيام', Icons.event_busy_rounded, NoorColors.orange, 'الاشتراكات'),
    ];

    final attention = <_Todo>[
      if (pending.isNotEmpty) _Todo('${pending.length} تحويل لازم تتأكد منه وتفعّله', Icons.account_balance_wallet_rounded, 'الدفعات'),
      if (content.isNotEmpty) _Todo('${content.length} درس أو سؤال من الأساتذة بانتظار موافقتك', Icons.rate_review_rounded, 'المحتوى'),
      if (openTickets > 0) _Todo('$openTickets رسالة من الطلاب ما انرد عليها', Icons.mark_chat_unread_rounded, 'الدعم'),
      if (endingSoon > 0) _Todo('$endingSoon اشتراك قرّب يخلص: فرصة تذكّر أصحابها', Icons.alarm_rounded, 'الاشتراكات'),
    ];

    final byGovernorate = <String, int>{};
    for (final s in students) {
      final g = s.profile.governorate.isEmpty ? 'غير محدد' : s.profile.governorate;
      byGovernorate[g] = (byGovernorate[g] ?? 0) + 1;
    }
    final govs = byGovernorate.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    final bySource = <GrantSource, int>{};
    for (final s in active) {
      bySource[s.source] = (bySource[s.source] ?? 0) + 1;
    }

    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 860;
        final perRow = box.maxWidth >= 560 ? 4 : 2;
        const gap = 12.0;
        final tileWidth = (box.maxWidth - gap * (perRow - 1)) / perRow;

        final kpiGrid = Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final k in kpis) SizedBox(width: tileWidth, child: _KpiTile(data: k, onTap: () => onOpen(k.section))),
          ],
        );

        final attentionCard = _Card(
          title: 'بحاجة لانتباهك',
          icon: Icons.notifications_active_rounded,
          child: attention.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle_rounded, color: palette.success),
                      const SizedBox(width: 10),
                      const Expanded(child: Text('كل شي تمام، ما في شي معلّق هلق.', style: TextStyle(fontSize: 15))),
                    ],
                  ),
                )
              : Column(
                  children: [
                    for (final t in attention)
                      Material(
                        type: MaterialType.transparency,
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(t.icon, color: palette.warm),
                          title: Text(t.text, style: const TextStyle(fontSize: 14.5)),
                          trailing: Icon(Icons.chevron_left_rounded, color: palette.muted),
                          onTap: () => onOpen(t.section),
                        ),
                      ),
                  ],
                ),
        );

        final incomeCard = _Card(
          title: 'الدخل آخر ٦ أشهر',
          icon: Icons.bar_chart_rounded,
          child: _IncomeBars(months: months, values: income),
        );

        final govCard = _Card(
          title: 'الطلاب حسب المحافظة',
          icon: Icons.place_rounded,
          child: govs.isEmpty
              ? _muted(context, 'لسا ما في طلاب مسجلين.')
              : Column(
                  children: [
                    for (final g in govs.take(6))
                      _ShareBar(label: g.key, value: g.value, total: students.length, color: NoorColors.blue),
                  ],
                ),
        );

        final subsCard = _Card(
          title: 'الاشتراكات الفعّالة حسب النوع',
          icon: Icons.pie_chart_rounded,
          child: active.isEmpty
              ? _muted(context, 'ما في اشتراكات فعّالة هلق.')
              : Column(
                  children: [
                    for (final e in bySource.entries)
                      _ShareBar(
                        label: e.key.label,
                        value: e.value,
                        total: active.length,
                        color: switch (e.key) {
                          GrantSource.payment => NoorColors.mint,
                          GrantSource.institute => NoorColors.violet,
                          GrantSource.grant => NoorColors.sun,
                          GrantSource.demo => NoorColors.sky,
                        },
                      ),
                  ],
                ),
        );

        final activityCard = _Card(
          title: 'آخر النشاطات',
          icon: Icons.history_rounded,
          action: TextButton(onPressed: () => onOpen('السجل'), child: const Text('كل السجل')),
          child: audit.isEmpty
              ? _muted(context, 'لسا ما في عمليات مسجلة.')
              : Column(children: [for (final a in audit.take(6)) _ActivityRow(entry: a, now: now)]),
        );

        final shortcuts = _Card(
          title: 'اختصارات',
          icon: Icons.bolt_rounded,
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _Shortcut(icon: Icons.qr_code_2_rounded, label: 'ولّد أكواد للمعهد', onTap: () => onOpen('الأكواد')),
              _Shortcut(icon: Icons.campaign_rounded, label: 'إعلان جديد', onTap: () => context.push('/admin/announce')),
              _Shortcut(icon: Icons.person_add_rounded, label: 'أضف أستاذ أو موظف', onTap: () => onOpen('الفريق')),
              _Shortcut(icon: Icons.sell_rounded, label: 'عدّل الأسعار', onTap: () => onOpen('الأسعار')),
              _Shortcut(icon: Icons.search_rounded, label: 'دوّر على طالب', onTap: () => onOpen('الطلاب')),
            ],
          ),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name.isEmpty ? '$hello 👋' : '$hello يا $name 👋',
                          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text('${_weekday(now)} ${shortDate(now)} · هيك وضع المنصة اليوم',
                          style: TextStyle(fontSize: 13.5, color: palette.muted)),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'تحديث الأرقام',
                  onPressed: () {
                    ref.invalidate(studentsProvider);
                    ref.invalidate(pendingPaymentsProvider);
                    ref.invalidate(allPaymentsProvider);
                    ref.invalidate(allSubscriptionsProvider);
                    ref.invalidate(pendingSubmissionsProvider);
                    ref.invalidate(allTicketsProvider);
                  },
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const SizedBox(height: 16),
            kpiGrid,
            const SizedBox(height: 16),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(children: [incomeCard, const SizedBox(height: gap), activityCard]),
                  ),
                  const SizedBox(width: gap),
                  Expanded(
                    flex: 2,
                    child: Column(
                      children: [
                        attentionCard,
                        const SizedBox(height: gap),
                        govCard,
                        const SizedBox(height: gap),
                        subsCard,
                      ],
                    ),
                  ),
                ],
              )
            else ...[
              attentionCard,
              const SizedBox(height: gap),
              incomeCard,
              const SizedBox(height: gap),
              govCard,
              const SizedBox(height: gap),
              subsCard,
              const SizedBox(height: gap),
              activityCard,
            ],
            const SizedBox(height: gap),
            shortcuts,
            const SizedBox(height: 10),
            Text(
              'نسب التوزيع (الأستاذ / المنصة / المعهد) بتنضبط من هون بعد ما يتفق الشركاء (البند ١ من القرارات المفتوحة).',
              style: TextStyle(fontSize: 12.5, height: 1.6, color: palette.muted),
            ),
          ],
        );
      },
    );
  }
}

String _weekday(DateTime d) =>
    const ['الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'][d.weekday - 1];

const _monthNames = ['كانون٢', 'شباط', 'آذار', 'نيسان', 'أيار', 'حزيران', 'تموز', 'آب', 'أيلول', 'تشرين١', 'تشرين٢', 'كانون١'];

Widget _muted(BuildContext context, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(text, style: TextStyle(fontSize: 14, color: NoorPalette.of(context).muted)),
    );

class _KpiData {
  const _KpiData(this.value, this.label, this.icon, this.color, this.section, {this.note, this.noteGood, this.alert = false});

  final String value;
  final String label;
  final IconData icon;
  final Color color;
  final String section;
  final String? note;
  final bool? noteGood;
  final bool alert;
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({required this.data, required this.onTap});

  final _KpiData data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    return Material(
      color: scheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: data.alert ? data.color.withValues(alpha: 0.7) : palette.border, width: data.alert ? 1.4 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(color: data.color.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(12)),
                child: Icon(data.icon, color: data.color, size: 22),
              ),
              const SizedBox(height: 12),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(data.value, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 2),
              Text(data.label, maxLines: 2, style: TextStyle(fontSize: 13, color: palette.muted)),
              if (data.note != null) ...[
                const SizedBox(height: 6),
                Text(
                  data.note!,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: data.noteGood == false ? scheme.error : palette.success,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Todo {
  const _Todo(this.text, this.icon, this.section);

  final String text;
  final IconData icon;
  final String section;
}

/// A titled card on the overview.
class _Card extends StatelessWidget {
  const _Card({required this.title, required this.icon, required this.child, this.action});

  final String title;
  final IconData icon;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: palette.accentText),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
              if (action != null) action!,
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _IncomeBars extends StatelessWidget {
  const _IncomeBars({required this.months, required this.values});

  final List<DateTime> months;
  final List<int> values;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final top = values.fold<int>(0, math.max);
    if (top == 0) return _muted(context, 'لسا ما في دخل مسجّل بهالفترة.');
    const height = 150.0;
    return SizedBox(
      height: height + 48,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Tooltip(
                message: formatSyp(values[i]),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        _compact(values[i]),
                        style: TextStyle(fontSize: 11, color: palette.muted),
                      ),
                      const SizedBox(height: 4),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: values[i] / top),
                        duration: Duration(milliseconds: 500 + i * 80),
                        curve: Curves.easeOutCubic,
                        builder: (context, f, _) => Container(
                          height: math.max(4.0, height * f),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            color: i == values.length - 1 ? NoorColors.blue : NoorColors.blue.withValues(alpha: 0.35),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(_monthNames[months[i].month - 1], style: TextStyle(fontSize: 11.5, color: palette.muted)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  static String _compact(int v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}م';
    if (v >= 1000) return '${(v / 1000).round()}ألف';
    return '$v';
  }
}

class _ShareBar extends StatelessWidget {
  const _ShareBar({required this.label, required this.value, required this.total, required this.color});

  final String label;
  final int value;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final f = total == 0 ? 0.0 : value / total;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
              Text('$value · ${(f * 100).round()}%', style: TextStyle(fontSize: 12.5, color: palette.muted)),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: f,
              minHeight: 8,
              color: color,
              backgroundColor: color.withValues(alpha: 0.14),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.entry, required this.now});

  final AuditEntry entry;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final ago = now.difference(entry.at);
    final when = ago.inMinutes < 1
        ? 'هلق'
        : ago.inMinutes < 60
            ? 'من ${ago.inMinutes} د'
            : ago.inHours < 24
                ? 'من ${ago.inHours} س'
                : shortDate(entry.at);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6),
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: palette.accentText, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${entry.actor} · ${entry.action}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                if (entry.detail.isNotEmpty)
                  Text(entry.detail, style: TextStyle(fontSize: 12.5, color: palette.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          Text(when, style: TextStyle(fontSize: 12, color: palette.muted)),
        ],
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(onPressed: onTap, icon: Icon(icon, size: 19), label: Text(label));
}

// ───────────────────────────── Students ─────────────────────────────

enum _StudentFilter {
  all('الكل'),
  subscribed('مشتركين'),
  notSubscribed('بلا اشتراك'),
  newThisWeek('جدد هالأسبوع');

  const _StudentFilter(this.label);
  final String label;
}

/// Every student with search and filters; tap one for their details,
/// subscriptions and payments (guide v1.10).
class AdminStudentsTab extends ConsumerStatefulWidget {
  const AdminStudentsTab({super.key});

  @override
  ConsumerState<AdminStudentsTab> createState() => _AdminStudentsTabState();
}

class _AdminStudentsTabState extends ConsumerState<AdminStudentsTab> {
  final _search = TextEditingController();
  _StudentFilter _filter = _StudentFilter.all;
  String? _governorate;
  int _shown = 40;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final now = DateTime.now();
    final subs = ref.watch(allSubscriptionsProvider).value ?? const <Subscription>[];
    final payments = ref.watch(allPaymentsProvider).value ?? const <PaymentRequest>[];
    final activeByUser = <String, List<Subscription>>{};
    for (final s in subs.where((s) => s.isActive(now))) {
      activeByUser.putIfAbsent(s.userId, () => []).add(s);
    }

    return ref.watch(studentsProvider).when(
          loading: () => const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator())),
          error: (e, _) => Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Text('ما قدرنا نجيب قائمة الطلاب.', style: TextStyle(fontSize: 15)),
                const SizedBox(height: 10),
                OutlinedButton(onPressed: () => ref.invalidate(studentsProvider), child: const Text('جرّب مرة تانية')),
              ],
            ),
          ),
          data: (all) {
            final q = _search.text.trim();
            final weekAgo = now.subtract(const Duration(days: 7));
            final governorates = {for (final s in all) if (s.profile.governorate.isNotEmpty) s.profile.governorate}.toList()..sort();
            final list = all.where((s) {
              if (q.isNotEmpty && !s.profile.fullName.contains(q) && !s.profile.phone.contains(q) && !s.profile.parentPhone.contains(q)) {
                return false;
              }
              if (_governorate != null && s.profile.governorate != _governorate) return false;
              final subscribed = activeByUser.containsKey(s.id);
              return switch (_filter) {
                _StudentFilter.all => true,
                _StudentFilter.subscribed => subscribed,
                _StudentFilter.notSubscribed => !subscribed,
                _StudentFilter.newThisWeek => s.joinedAt != null && s.joinedAt!.isAfter(weekAgo),
              };
            }).toList();
            final subscribedCount = all.where((s) => activeByUser.containsKey(s.id)).length;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: _MiniStat(value: '${all.length}', label: 'كل الطلاب')),
                    const SizedBox(width: 10),
                    Expanded(child: _MiniStat(value: '$subscribedCount', label: 'عندهم اشتراك فعّال')),
                    const SizedBox(width: 10),
                    Expanded(child: _MiniStat(value: '${all.length - subscribedCount}', label: 'بلا اشتراك')),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _search,
                  onChanged: (_) => setState(() => _shown = 40),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    hintText: 'دوّر بالاسم أو رقم الطالب أو رقم ولي الأمر',
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => setState(() {
                              _search.clear();
                              _shown = 40;
                            }),
                          ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final f in _StudentFilter.values)
                      ChoiceChip(
                        label: Text(f.label),
                        selected: f == _filter,
                        onSelected: (_) => setState(() {
                          _filter = f;
                          _shown = 40;
                        }),
                      ),
                    DropdownButton<String?>(
                      value: _governorate,
                      hint: const Text('كل المحافظات'),
                      underline: const SizedBox.shrink(),
                      items: [
                        const DropdownMenuItem<String?>(value: null, child: Text('كل المحافظات')),
                        for (final g in governorates) DropdownMenuItem<String?>(value: g, child: Text(g)),
                      ],
                      onChanged: (v) => setState(() {
                        _governorate = v;
                        _shown = 40;
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text('${list.length} طالب', style: TextStyle(fontSize: 13.5, color: palette.muted)),
                const SizedBox(height: 8),
                if (list.isEmpty)
                  _muted(context, 'ما في طلاب بهالبحث.')
                else
                  for (final s in list.take(_shown))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _StudentCard(
                        student: s,
                        active: activeByUser[s.id] ?? const [],
                        now: now,
                        onTap: () => _openStudent(
                          context,
                          s,
                          subs.where((x) => x.userId == s.id).toList(),
                          payments.where((p) => p.userId == s.id).toList(),
                        ),
                      ),
                    ),
                if (list.length > _shown)
                  Center(
                    child: TextButton(
                      onPressed: () => setState(() => _shown += 40),
                      child: Text('عرض المزيد (باقي ${list.length - _shown})'),
                    ),
                  ),
              ],
            );
          },
        );
  }

  void _openStudent(BuildContext context, StudentRow s, List<Subscription> subs, List<PaymentRequest> payments) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.95,
        builder: (context, scroll) => _StudentDetails(student: s, subs: subs, payments: payments, scroll: scroll),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: palette.accentText)),
          Text(label, style: TextStyle(fontSize: 12.5, color: palette.muted)),
        ],
      ),
    );
  }
}

class _StudentCard extends StatelessWidget {
  const _StudentCard({required this.student, required this.active, required this.now, required this.onTap});

  final StudentRow student;
  final List<Subscription> active;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    final p = student.profile;
    final daysLeft = active.isEmpty ? 0 : active.map((s) => s.daysLeft(now)).reduce(math.max);
    return Material(
      color: scheme.surfaceContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: palette.border)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: NoorColors.blue.withValues(alpha: 0.18),
                child: Text(p.fullName.trim().isEmpty ? '؟' : p.fullName.trim().characters.first,
                    style: TextStyle(fontWeight: FontWeight.w700, color: palette.accentText)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.fullName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(
                      [p.governorate, p.targetSpecialization].where((x) => x.isNotEmpty).join(' · '),
                      style: TextStyle(fontSize: 12.5, color: palette.muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(p.phone, textDirection: TextDirection.ltr, style: TextStyle(fontSize: 12.5, color: palette.muted)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              active.isEmpty
                  ? Tag('بلا اشتراك', color: palette.muted)
                  : Tag('مشترك · $daysLeft يوم', color: palette.success),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudentDetails extends ConsumerWidget {
  const _StudentDetails({required this.student, required this.subs, required this.payments, required this.scroll});

  final StudentRow student;
  final List<Subscription> subs;
  final List<PaymentRequest> payments;
  final ScrollController scroll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    final p = student.profile;
    final now = DateTime.now();
    final devices = ref.watch(devicesOfProvider(student.id)).value ?? const <BoundDevice>[];
    Widget line(String label, String value, {bool copy = false, bool ltr = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              SizedBox(width: 130, child: Text(label, style: TextStyle(fontSize: 13.5, color: palette.muted))),
              Expanded(
                child: Text(value.isEmpty ? '—' : value,
                    textDirection: ltr ? TextDirection.ltr : null,
                    textAlign: TextAlign.start,
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
              ),
              if (copy && value.isNotEmpty)
                IconButton(
                  tooltip: 'نسخ',
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: value));
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('انتسخ')));
                  },
                ),
            ],
          ),
        );
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      children: [
        Text(p.fullName, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        line('رقم الطالب', p.phone, copy: true, ltr: true),
        line('رقم ولي الأمر', p.parentPhone, copy: true, ltr: true),
        line('المحافظة', p.governorate),
        line('التخصص اللي بدو ياه', p.targetSpecialization),
        line('تاريخ التسجيل', student.joinedAt == null ? '' : shortDate(student.joinedAt!)),
        const SectionLabel('الأجهزة'),
        for (final kind in DeviceKind.values)
          line(kind.label, () {
            final bound = devices.where((d) => d.kind == kind);
            if (bound.isEmpty) return 'فاضي';
            final d = bound.first;
            return '${d.name} · من ${shortDate(d.boundAt)}';
          }()),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.phonelink_erase_rounded, size: 19),
            label: const Text('تصفير الأجهزة'),
            onPressed: devices.isEmpty
                ? null
                : () async {
                    final sure = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('تصفير أجهزة الطالب؟'),
                        content: Text('${p.fullName} رح يقدر يربط موبايل وكمبيوتر جداد بأول دخول.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('لا')),
                          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('صفّر')),
                        ],
                      ),
                    );
                    if (sure != true) return;
                    await ref.read(deviceRegistryProvider).reset(student.id);
                    ref.invalidate(devicesOfProvider(student.id));
                    ref.read(auditProvider.notifier).add('صفّر أجهزة طالب', p.fullName);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('انصفّرت الأجهزة')));
                    }
                  },
          ),
        ),
        const SectionLabel('الاشتراكات'),
        if (subs.isEmpty)
          _muted(context, 'ما عندو اشتراكات.')
        else
          for (final s in subs)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(s.label, style: const TextStyle(fontSize: 14.5)),
              subtitle: Text('${s.source.label} · لـ ${shortDate(s.endsAt)}${s.frozen ? ' · مجمّد' : ''}'),
              trailing: s.isActive(now) ? Tag('${s.daysLeft(now)} يوم', color: palette.success) : Tag('منتهي', color: palette.muted),
            ),
        const SectionLabel('الدفعات'),
        if (payments.isEmpty)
          _muted(context, 'ما في دفعات.')
        else
          for (final pay in payments)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('${formatSyp(pay.amountSyp)} · ${pay.method.label}', style: const TextStyle(fontSize: 14.5)),
              subtitle: Text('${shortDate(pay.createdAt)} · ${pay.choice.label}'),
              trailing: Tag(pay.status.label, color: statusColor(context, pay.status)),
            ),
      ],
    );
  }
}
