import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/assessment_state.dart';
import '../../app/theme.dart';
import '../../domain/placement.dart';
import '../../domain/studio.dart';
import '../../widgets/math_text.dart';
import '../../widgets/noor_fields.dart';
import '../../widgets/segmented.dart';
import '../billing/billing_widgets.dart';

/// «تحديد المستوى» in the teacher dashboard (guide v1.13): the teacher writes
/// the foundation placement questions for their subject.
class PlacementBankTab extends ConsumerStatefulWidget {
  const PlacementBankTab({super.key, required this.subjectKey});

  final String subjectKey;

  static const levels = ['سهل', 'متوسط', 'صعب'];

  @override
  ConsumerState<PlacementBankTab> createState() => _PlacementBankTabState();
}

class _PlacementBankTabState extends ConsumerState<PlacementBankTab> {
  static const _letters = ['أ', 'ب', 'ج', 'د'];
  final _topic = TextEditingController();
  final _text = TextEditingController();
  final _options = List.generate(4, (_) => TextEditingController());
  int _level = 1;
  int? _correct;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_topic, _text, ..._options]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final options = [for (final c in _options) c.text.trim()];
    final error = _topic.text.trim().isEmpty
        ? 'اكتب الموضوع (مثلاً: المعادلات)'
        : validateQuestionDraft(text: _text.text, options: options, correct: _correct);
    setState(() => _error = error);
    if (error != null) return;
    setState(() => _saving = true);
    try {
      await ref.read(assessmentRepositoryProvider).addPlacement(
            widget.subjectKey,
            PlacementQuestion(
              id: '',
              topic: _topic.text.trim(),
              level: _level + 1,
              text: _text.text.trim(),
              options: options,
              correct: _correct!,
            ),
          );
      ref.invalidate(placementOfProvider(widget.subjectKey));
      ref.invalidate(placementBankProvider);
      _text.clear();
      for (final c in _options) {
        c.clear();
      }
      if (mounted) {
        setState(() => _correct = null);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('انضاف السؤال لتحديد المستوى')));
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'ما انحفظ، جرّب مرة تانية');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete(PlacementQuestion q) async {
    await ref.read(assessmentRepositoryProvider).deletePlacement(q.id);
    ref.invalidate(placementOfProvider(widget.subjectKey));
    ref.invalidate(placementBankProvider);
  }

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    final mine = ref.watch(placementOfProvider(widget.subjectKey)).value ?? const <PlacementQuestion>[];
    final topics = <String, int>{};
    for (final q in mine) {
      topics[q.topic] = (topics[q.topic] ?? 0) + 1;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'أسئلة اختبار تحديد المستوى لقسم التأسيس. الاختبار بيبلش كل موضوع بسؤال متوسط، '
          'وإذا جاوب صح بيطلع لسؤال أصعب، وإذا غلط بينزل لأسهل. فحط لكل موضوع أسئلة بالمستويات التلاتة.',
          style: TextStyle(fontSize: 14, height: 1.7, color: palette.muted),
        ),
        const SizedBox(height: 12),
        NoorTextField(label: 'الموضوع', controller: _topic, hint: 'مثلاً: المعادلات، القوى والجذور'),
        const SizedBox(height: 10),
        NoorSegmented(
          items: [for (final l in PlacementBankTab.levels) SegmentItem(l)],
          index: _level,
          onChanged: (i) => setState(() => _level = i),
        ),
        const SizedBox(height: 10),
        NoorTextField(label: 'نص السؤال', controller: _text, hint: r'بتقدر تكتب LaTeX بين $…$', maxLines: 3),
        for (var i = 0; i < 4; i++) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: NoorTextField(label: 'الخيار ${_letters[i]}', controller: _options[i])),
              IconButton(
                tooltip: 'الجواب الصح',
                onPressed: () => setState(() => _correct = i),
                icon: Icon(
                  _correct == i ? Icons.check_circle_rounded : Icons.radio_button_off_rounded,
                  color: _correct == i ? scheme.primary : palette.muted,
                ),
              ),
            ],
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: TextStyle(color: scheme.error)),
        ],
        const SizedBox(height: 12),
        FilledButton(onPressed: _saving ? null : _save, child: const Text('أضف السؤال')),
        SectionLabel('أسئلتي (${mine.length})'),
        if (topics.isNotEmpty)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [for (final e in topics.entries) Tag('${e.key} · ${e.value}')],
          ),
        const SizedBox(height: 8),
        if (mine.isEmpty) Text('لسا ما أضفت أسئلة.', style: TextStyle(color: palette.muted)),
        for (final q in mine)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Panel(
              padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${q.topic} · ${PlacementBankTab.levels[(q.level - 1).clamp(0, 2)]}',
                            style: TextStyle(fontSize: 12.5, color: palette.muted)),
                        MathText(q.text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                        Text('الجواب: ${q.options[q.correct]}', style: TextStyle(fontSize: 13, color: palette.success)),
                      ],
                    ),
                  ),
                  IconButton(tooltip: 'حذف', onPressed: () => _delete(q), icon: const Icon(Icons.delete_outline_rounded, size: 20)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
