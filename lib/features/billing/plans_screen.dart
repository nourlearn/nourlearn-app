import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/billing_state.dart';
import '../../app/learning.dart';
import '../../app/theme.dart';
import '../../domain/billing.dart';
import '../../domain/content.dart';
import '../../widgets/noor_fields.dart';
import '../../widgets/noor_icon.dart';
import '../../widgets/segmented.dart';
import 'billing_widgets.dart';

/// Pick what to subscribe to: track, subject or bundle, tier and period.
class PlansScreen extends ConsumerStatefulWidget {
  const PlansScreen({super.key, this.subjectId});

  /// Preselects one subject when opened from a locked lesson.
  final String? subjectId;

  static const continueLabel = 'كمّل للدفع';

  @override
  ConsumerState<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends ConsumerState<PlansScreen> {
  late String _trackId;
  PlanScope _scope = PlanScope.bundle;
  String? _subjectId;
  PlanTier _tier = PlanTier.standard;
  PlanPeriod _period = PlanPeriod.quarter;

  @override
  void initState() {
    super.initState();
    final s = widget.subjectId;
    if (s != null && s.contains('-')) {
      _trackId = s.substring(0, s.indexOf('-'));
      _scope = PlanScope.subject;
      _subjectId = s;
    } else {
      _trackId = ref.read(selectedTrackProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    if (!ref.watch(paymentsEnabledProvider)) {
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const PageHeader(title: 'الاشتراك'),
                const SizedBox(height: 20),
                Text(
                  'الاشتراك بيتم من موقع المنصة أو من المعهد. إذا عندك كود تفعيل، فوت عليه من «حسابي».',
                  style: TextStyle(fontSize: 15.5, height: 1.7, color: palette.muted),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final tracks = ref.watch(tracksProvider).value ?? const <Track>[];
    final subjects = ref.watch(subjectsProvider(_trackId)).value ?? const <Subject>[];
    final track = tracks.where((t) => t.id == _trackId).toList();
    final trackTitle = track.isEmpty ? '' : track.first.title;
    final subject = subjects.where((s) => s.id == _subjectId).toList();
    final ready = _scope == PlanScope.bundle || subject.isNotEmpty;

    final choice = PlanChoice(
      trackId: _trackId,
      trackTitle: trackTitle,
      scope: _scope,
      tier: _tier,
      period: _period,
      subjectId: _scope == PlanScope.subject ? _subjectId : null,
      subjectTitle: _scope == PlanScope.subject && subject.isNotEmpty ? subject.first.title : null,
    );

    return Scaffold(
      body: SafeArea(
        child: ref.watch(pricesProvider).when(
              loading: () => const AsyncStateView(),
              error: (e, _) => AsyncStateView(error: e),
              data: (prices) => Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                      children: [
                        const PageHeader(
                          title: 'اختار اشتراكك',
                          subtitle: 'الاشتراك شهري من يوم التفعيل، وكل ما طوّلت المدة بتوفّر أكتر.',
                        ),
                        const SectionLabel('المسار'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final t in tracks)
                              ChoiceChip(
                                label: Text(t.title),
                                selected: t.id == _trackId,
                                onSelected: (_) => setState(() {
                                  _trackId = t.id;
                                  _subjectId = null;
                                }),
                              ),
                          ],
                        ),
                        const SectionLabel('شو بدك تشترك'),
                        NoorSegmented(
                          items: const [
                            SegmentItem('كل المواد', icon: NoorIcons.books),
                            SegmentItem('مادة وحدة', icon: NoorIcons.file),
                          ],
                          index: _scope == PlanScope.bundle ? 0 : 1,
                          onChanged: (i) => setState(() => _scope = i == 0 ? PlanScope.bundle : PlanScope.subject),
                        ),
                        if (_scope == PlanScope.subject) ...[
                          const SizedBox(height: 12),
                          NoorSelectField(
                            label: 'المادة',
                            hint: 'اختار المادة',
                            icon: NoorIcons.books,
                            options: [for (final s in subjects) s.title],
                            value: subject.isEmpty ? null : subject.first.title,
                            onSelected: (title) => setState(
                              () => _subjectId = subjects.firstWhere((s) => s.title == title).id,
                            ),
                          ),
                        ] else ...[
                          const SizedBox(height: 8),
                          Text(
                            'الباقة الكاملة أرخص من الاشتراك بكل مادة لحالها.',
                            style: TextStyle(fontSize: 13.5, color: palette.muted),
                          ),
                        ],
                        const SectionLabel('الباقة'),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final tier in PlanTier.values) ...[
                              if (tier != PlanTier.values.first) const SizedBox(width: 10),
                              Expanded(
                                child: _TierCard(
                                  tier: tier,
                                  monthlyUsd: prices.monthlyUsd(
                                    PlanChoice(
                                      trackId: _trackId,
                                      trackTitle: trackTitle,
                                      scope: _scope,
                                      tier: tier,
                                      period: PlanPeriod.month,
                                    ),
                                  ),
                                  sypPerUsd: prices.sypPerUsd,
                                  tutorQuestions: prices.tutorQuestionsOf(tier),
                                  photos: prices.photosOf(tier),
                                  selected: tier == _tier,
                                  onTap: () => setState(() => _tier = tier),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SectionLabel('المدة'),
                        for (final p in PlanPeriod.values)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: ChoiceCard(
                              selected: p == _period,
                              onTap: () => setState(() => _period = p),
                              child: Row(
                                children: [
                                  Icon(
                                    p == _period ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                                    color: p == _period ? Theme.of(context).colorScheme.primary : palette.muted,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(p.label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                                  ),
                                  if (prices.discountOf(p) > 0) Tag('وفّر ${prices.discountOf(p)}٪'),
                                  const SizedBox(width: 10),
                                  Text(
                                    formatSyp(prices.totalSyp(
                                      PlanChoice(
                                        trackId: _trackId,
                                        trackTitle: trackTitle,
                                        scope: _scope,
                                        tier: _tier,
                                        period: p,
                                      ),
                                    )),
                                    style: TextStyle(fontSize: 14, color: palette.muted),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        const SizedBox(height: 6),
                        Text(
                          'الأسعار محسوبة على سعر صرف ${prices.sypPerUsd.toStringAsFixed(0)} ل.س للدولار، والإدارة بتحدّثه.',
                          style: TextStyle(fontSize: 12.5, color: palette.muted),
                        ),
                      ],
                    ),
                  ),
                  _TotalBar(
                    amount: ready ? formatSyp(prices.totalSyp(choice)) : '—',
                    usd: ready ? formatUsd(prices.totalUsd(choice)) : '',
                    onContinue: ready ? () => context.push('/pay', extra: choice) : null,
                  ),
                ],
              ),
            ),
      ),
    );
  }
}

class _TierCard extends StatelessWidget {
  const _TierCard({
    required this.tier,
    required this.monthlyUsd,
    required this.sypPerUsd,
    required this.tutorQuestions,
    required this.photos,
    required this.selected,
    required this.onTap,
  });

  final int tutorQuestions;
  final int photos;
  final PlanTier tier;
  final double monthlyUsd;
  final double sypPerUsd;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final monthlySyp = ((monthlyUsd * sypPerUsd / 50).ceil() * 50).toInt();
    Widget line(String text) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: NoorIcon(NoorIcons.check, size: 15, color: palette.accentText),
              ),
              const SizedBox(width: 6),
              Expanded(child: Text(text, style: const TextStyle(fontSize: 13, height: 1.45))),
            ],
          ),
        );
    return ChoiceCard(
      selected: selected,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(tier.label, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
              if (tier == PlanTier.premium) const Tag('الأقوى'),
            ],
          ),
          const SizedBox(height: 6),
          Text(formatSyp(monthlySyp), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: palette.accentText)),
          Text('بالشهر · ${formatUsd(monthlyUsd)}', style: TextStyle(fontSize: 12, color: palette.muted)),
          line('كل الدروس والملفات والاختبارات'),
          line('$tutorQuestions سؤال للمدرس الذكي باليوم'),
          line('$photos صور مسائل باليوم'),
        ],
      ),
    );
  }
}

class _TotalBar extends StatelessWidget {
  const _TotalBar({required this.amount, required this.usd, required this.onContinue});

  final String amount;
  final String usd;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        border: Border(top: BorderSide(color: palette.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('المجموع', style: TextStyle(fontSize: 13, color: palette.muted)),
                Text(amount, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                if (usd.isNotEmpty) Text(usd, style: TextStyle(fontSize: 12.5, color: palette.muted)),
              ],
            ),
          ),
          SizedBox(
            width: 170,
            child: FilledButton(onPressed: onContinue, child: const Text(PlansScreen.continueLabel)),
          ),
        ],
      ),
    );
  }
}
