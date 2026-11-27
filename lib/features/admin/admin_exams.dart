import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/assessment_state.dart';
import '../../app/learning.dart';
import '../../app/theme.dart';
import '../../core/digits.dart';
import '../../domain/big_exam.dart';
import '../../domain/content.dart';
import '../../widgets/noor_fields.dart';
import '../../widgets/segmented.dart';
import '../billing/billing_widgets.dart';

String _two(int n) => n.toString().padLeft(2, '0');

/// Schedule the comprehensive exam for a track: day, hour and length.
class AdminExamsTab extends ConsumerStatefulWidget {
  const AdminExamsTab({super.key});

  @override
  ConsumerState<AdminExamsTab> createState() => _AdminExamsTabState();
}

class _AdminExamsTabState extends ConsumerState<AdminExamsTab> {
  static const _lengths = [60, 90, 120, 180];
  String _trackId = 'intensive';
  final _title = TextEditingController(text: 'الامتحان الشامل');
  DateTime? _day;
  TimeOfDay _time = const TimeOfDay(hour: 18, minute: 0);
  int _lengthIndex = 1;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _save(List<Track> tracks) async {
    final day = _day;
    if (_title.text.trim().length < 3 || day == null) {
      setState(() => _error = 'اكتب العنوان واختار اليوم');
      return;
    }
    final start = DateTime(day.year, day.month, day.day, _time.hour, _time.minute);
    final trackTitle = tracks.where((t) => t.id == _trackId).map((t) => t.title).join();
    await ref.read(assessmentRepositoryProvider).schedule(
          ScheduledExam(
            id: 'big-$_trackId-${start.millisecondsSinceEpoch}',
            title: '${_title.text.trim()} · $trackTitle',
            trackId: _trackId,
            startsAt: start,
            minutes: _lengths[_lengthIndex],
          ),
        );
    ref.invalidate(scheduledExamsProvider);
    if (!mounted) return;
    setState(() => _error = null);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('انحدد الموعد وبيوصل إشعار للطلاب')));
  }

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final tracks = ref.watch(tracksProvider).value ?? const <Track>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in tracks)
              ChoiceChip(label: Text(t.title), selected: t.id == _trackId, onSelected: (_) => setState(() => _trackId = t.id)),
          ],
        ),
        const SizedBox(height: 12),
        NoorTextField(label: 'العنوان', controller: _title),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () async {
                  final now = DateTime.now();
                  final d = await showDatePicker(
                    context: context,
                    firstDate: now,
                    lastDate: now.add(const Duration(days: 365)),
                    initialDate: _day ?? now.add(const Duration(days: 7)),
                  );
                  if (d != null) setState(() => _day = d);
                },
                child: Text(_day == null ? 'اختار اليوم' : shortDate(_day!)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton(
                onPressed: () async {
                  final t = await showTimePicker(context: context, initialTime: _time);
                  if (t != null) setState(() => _time = t);
                },
                child: Text('الساعة ${_two(_time.hour)}:${_two(_time.minute)}'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        NoorSegmented(
          items: [for (final m in _lengths) SegmentItem('$m د')],
          index: _lengthIndex,
          onChanged: (i) => setState(() => _lengthIndex = i),
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: 12),
        FilledButton(onPressed: () => _save(tracks), child: const Text('حدّد الموعد')),
        const SectionLabel('المواعيد'),
        ref.watch(scheduledExamsProvider).when(
              loading: () => const AsyncStateView(),
              error: (e, _) => AsyncStateView(error: e),
              data: (exams) => Column(
                children: [
                  for (final e in exams)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Panel(
                        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(e.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                                  Text(
                                    '${shortDate(e.startsAt)} · ${_two(e.startsAt.hour)}:${_two(e.startsAt.minute)} · ${e.minutes} دقيقة',
                                    style: TextStyle(fontSize: 13, color: palette.muted),
                                  ),
                                ],
                              ),
                            ),
                            Tag(switch (e.phase(DateTime.now())) {
                              ExamPhase.upcoming => 'قادم',
                              ExamPhase.open => 'شغّال',
                              ExamPhase.closed => 'انتهى',
                            }),
                            IconButton(
                              tooltip: 'إلغاء',
                              onPressed: () async {
                                await ref.read(assessmentRepositoryProvider).cancel(e.id);
                                ref.invalidate(scheduledExamsProvider);
                              },
                              icon: const Icon(Icons.delete_outline_rounded),
                            ),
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

/// Last year's admission averages (المفاضلة), entered by hand every year.
class CutoffsTab extends ConsumerStatefulWidget {
  const CutoffsTab({super.key});

  @override
  ConsumerState<CutoffsTab> createState() => _CutoffsTabState();
}

class _CutoffsTabState extends ConsumerState<CutoffsTab> {
  final Map<String, TextEditingController> _c = {};
  final _max = TextEditingController();
  final _newName = TextEditingController();
  List<String> _names = const [];
  bool _loaded = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [..._c.values, _max, _newName]) {
      c.dispose();
    }
    super.dispose();
  }

  void _add() {
    final n = _newName.text.trim();
    if (n.isEmpty || _names.contains(n)) return;
    setState(() {
      _names = [..._names, n];
      _c[n] = TextEditingController();
      _newName.clear();
    });
  }

  void _remove(String n) => setState(() {
        _names = [..._names]..remove(n);
        _c.remove(n)?.dispose();
      });

  Future<void> _save() async {
    final max = double.tryParse(normalizeDigits(_max.text.trim()));
    if (max == null || max <= 0) {
      setState(() => _error = 'اكتب المجموع الكامل (مثلاً 2400)');
      return;
    }
    final list = <Cutoff>[];
    for (final n in _names) {
      final v = double.tryParse(normalizeDigits(_c[n]!.text.trim()));
      if (v == null || v <= 0 || v > max) {
        setState(() => _error = 'مجموع «$n» لازم يكون بين 0 و ${totalLabel(max)}');
        return;
      }
      list.add(Cutoff(n, v));
    }
    await ref.read(assessmentRepositoryProvider).saveCutoffs(CutoffTable(maxTotal: max, items: list));
    ref.invalidate(cutoffsProvider);
    if (!mounted) return;
    setState(() => _error = null);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('انحفظت المفاضلة')));
  }

  String _num(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    return ref.watch(cutoffsProvider).when(
          loading: () => const AsyncStateView(),
          error: (e, _) => AsyncStateView(error: e),
          data: (table) {
            if (!_loaded) {
              _loaded = true;
              _max.text = _num(table.maxTotal);
              _names = [for (final c in table.items) c.specialization];
              for (final c in table.items) {
                _c[c.specialization] = TextEditingController(text: _num(c.total));
              }
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'مجاميع القبول للسنة الماضية. الطلاب بيشوفوا مجموعهم المتوقع جنبها. الأرقام الحالية تجريبية، لازم تنكتب الأرقام الحقيقية.',
                  style: TextStyle(fontSize: 14, height: 1.6, color: palette.muted),
                ),
                const SizedBox(height: 12),
                NoorTextField(
                  label: 'المجموع الكامل للفرع العلمي',
                  controller: _max,
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.right,
                ),
                const SectionLabel('التخصصات ومجموع القبول'),
                for (final n in _names)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: NoorTextField(
                            label: n,
                            controller: _c[n],
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.right,
                          ),
                        ),
                        IconButton(tooltip: 'حذف التخصص', onPressed: () => _remove(n), icon: const Icon(Icons.delete_outline_rounded)),
                      ],
                    ),
                  ),
                Row(
                  children: [
                    Expanded(child: NoorTextField(label: 'تخصص جديد', controller: _newName, hint: 'مثلاً: الهندسة الكيميائية')),
                    const SizedBox(width: 8),
                    OutlinedButton(onPressed: _add, child: const Text('أضف')),
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
                const SizedBox(height: 14),
                FilledButton(onPressed: _save, child: const Text('احفظ')),
              ],
            );
          },
        );
  }
}
