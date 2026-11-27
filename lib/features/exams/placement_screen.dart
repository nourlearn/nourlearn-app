import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/assessment_state.dart';
import '../../app/learning.dart';
import '../../app/theme.dart';
import '../../domain/placement.dart';
import '../../widgets/math_text.dart';
import '../../widgets/noor_icon.dart';
import '../../widgets/segmented.dart';
import '../billing/billing_widgets.dart';

const _letters = ['أ', 'ب', 'ج', 'د'];

/// Foundation placement: eight adaptive questions, then a level and a path.
class PlacementScreen extends ConsumerWidget {
  const PlacementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        body: SafeArea(
          child: ref.watch(placementBankProvider).when(
                loading: () => const AsyncStateView(),
                error: (e, _) => AsyncStateView(error: e),
                data: (bank) => _PlacementRunner(bank: bank),
              ),
        ),
      );
}

class _PlacementRunner extends ConsumerStatefulWidget {
  const _PlacementRunner({required this.bank});

  final List<PlacementQuestion> bank;

  @override
  ConsumerState<_PlacementRunner> createState() => _PlacementRunnerState();
}

class _PlacementRunnerState extends ConsumerState<_PlacementRunner> {
  late PlacementSession _session = PlacementSession(widget.bank);
  bool _started = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);

    if (!_started) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          const PageHeader(
            title: 'تحديد المستوى',
            subtitle: 'اختبار قصير بيتغيّر حسب أجوبتك، ليعرف من وين لازم تبلّش بالتأسيس.',
          ),
          const SizedBox(height: 20),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${_session.length} أسئلة · حوالي ٥ دقايق', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(
                  'المواضيع: ${_session.topics.join('، ')}.\nجاوب لحالك بدون آلة حاسبة، ومو مشكلة إذا ما عرفت.',
                  style: TextStyle(fontSize: 14.5, height: 1.7, color: palette.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(onPressed: () => setState(() => _started = true), child: const Text('يلا نبلّش')),
        ],
      );
    }

    if (_session.done) {
      final results = _session.results;
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          const PageHeader(title: 'مستواك'),
          const SizedBox(height: 16),
          Panel(
            highlight: true,
            child: Text(_session.overall, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.5)),
          ),
          const SectionLabel('حسب الموضوع'),
          for (final e in results.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(child: Text(e.key, style: const TextStyle(fontSize: 15.5))),
                  Tag(
                    e.value.label,
                    color: switch (e.value) {
                      TopicLevel.strong => Theme.of(context).brightness == Brightness.dark
                          ? const Color(0xFF6BCB8B)
                          : const Color(0xFF2E7D4F),
                      TopicLevel.partial => palette.accentText,
                      TopicLevel.weak => scheme.error,
                    },
                  ),
                ],
              ),
            ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: () {
              ref.read(selectedTrackProvider.notifier).select('foundation');
              context.go('/subject/foundation-math');
            },
            child: const Text('روح على رياضيات التأسيس'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => setState(() {
              _session = PlacementSession(widget.bank);
              _started = true;
            }),
            child: const Text('عيد الاختبار'),
          ),
        ],
      );
    }

    final q = _session.current;
    final n = _session.answered.length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        const PageHeader(title: 'تحديد المستوى'),
        const SizedBox(height: 14),
        Text('السؤال ${n + 1} من ${_session.length} · ${q.topic}', style: TextStyle(fontSize: 13.5, color: palette.muted)),
        const SizedBox(height: 8),
        NoorLinearSteps(total: _session.length, done: n),
        const SizedBox(height: 22),
        MathText(q.text, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, height: 1.6)),
        const SizedBox(height: 18),
        for (var i = 0; i < q.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ChoiceCard(
              selected: false,
              onTap: () => setState(() => _session.answer(i)),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: palette.border)),
                    alignment: Alignment.center,
                    child: Text(_letters[i], style: TextStyle(fontWeight: FontWeight.w700, color: palette.muted)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(q.options[i], style: const TextStyle(fontSize: 17))),
                ],
              ),
            ),
          ),
        const SizedBox(height: 6),
        TextButton.icon(
          onPressed: () => setState(() => _session.answer(-1)),
          icon: NoorIcon(NoorIcons.help, size: 18, color: palette.muted),
          label: Text('ما بعرف', style: TextStyle(color: palette.muted)),
        ),
      ],
    );
  }
}

/// Thin segments showing how far through a short test the student is.
class NoorLinearSteps extends StatelessWidget {
  const NoorLinearSteps({super.key, required this.total, required this.done});

  final int total;
  final int done;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    return Row(
      children: [
        for (var i = 0; i < total; i++)
          Expanded(
            child: Container(
              height: 4,
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                color: i < done ? scheme.primary : palette.border,
              ),
            ),
          ),
      ],
    );
  }
}
