import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/assessment_state.dart';
import '../../app/billing_state.dart';
import '../../app/device_state.dart';
import '../../app/flavor.dart';
import '../../app/learning.dart';
import '../../app/session.dart';
import '../../app/support_state.dart';
import '../../app/theme.dart';
import '../../app/theme_mode.dart';
import '../../core/arabic_text.dart';
import '../../domain/big_exam.dart';
import '../../domain/content.dart';
import '../../domain/devices.dart';
import '../../widgets/noor_icon.dart';
import '../../widgets/progress.dart';
import '../billing/billing_widgets.dart';

// ───────────────────────────── Settings ─────────────────────────────

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static String deviceName() => thisDeviceName();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    final userId = ref.watch(sessionProvider).user?.id;
    final devices = userId == null ? const <BoundDevice>[] : (ref.watch(devicesOfProvider(userId)).value ?? const <BoundDevice>[]);
    final prefs = ref.watch(notificationPrefsProvider);
    final setPrefs = ref.read(notificationPrefsProvider.notifier).update;
    final mode = ref.watch(themeModeProvider);

    Widget card(List<Widget> children) => Material(
          color: scheme.surfaceContainer,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: palette.border)),
          child: Column(children: children),
        );

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            const PageHeader(title: 'الإعدادات'),
            const SectionLabel('الشكل'),
            card([
              RadioGroup<ThemeMode>(
                groupValue: mode,
                onChanged: (m) {
                  if (m != null) ref.read(themeModeProvider.notifier).set(m);
                },
                child: const Column(
                  children: [
                    RadioListTile(value: ThemeMode.light, title: Text('الفاتح (الأساسي)')),
                    RadioListTile(value: ThemeMode.dark, title: Text('الليلي')),
                    RadioListTile(value: ThemeMode.system, title: Text('متل الجهاز')),
                  ],
                ),
              ),
            ]),
            const SectionLabel('الإشعارات'),
            card([
              SwitchListTile(
                value: prefs.newLessons,
                onChanged: (v) => setPrefs(prefs.copyWith(newLessons: v)),
                title: const Text('دروس ومكثّفات جديدة'),
              ),
              SwitchListTile(
                value: prefs.exams,
                onChanged: (v) => setPrefs(prefs.copyWith(exams: v)),
                title: const Text('مواعيد الامتحان الشامل'),
              ),
              SwitchListTile(
                value: prefs.subscription,
                onChanged: (v) => setPrefs(prefs.copyWith(subscription: v)),
                title: const Text('قرب انتهاء الاشتراك'),
              ),
              SwitchListTile(
                value: prefs.studyReminder,
                onChanged: (v) => setPrefs(prefs.copyWith(studyReminder: v)),
                title: const Text('تذكير بالدراسة'),
                subtitle: Text('كل يوم الساعة ${prefs.reminderHour}:00', style: TextStyle(color: palette.muted)),
              ),
              if (prefs.studyReminder)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: Slider(
                    value: prefs.reminderHour.toDouble(),
                    min: 8,
                    max: 22,
                    divisions: 14,
                    label: '${prefs.reminderHour}:00',
                    onChanged: (v) => setPrefs(prefs.copyWith(reminderHour: v.round())),
                  ),
                ),
            ]),
            const SectionLabel('أجهزتي'),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final kind in DeviceKind.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          NoorIcon(NoorIcons.devices, size: 22, color: palette.accentText),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              () {
                                final bound = devices.where((d) => d.kind == kind);
                                return bound.isEmpty ? '${kind.label}: فاضي' : '${kind.label}: ${bound.first.name}';
                              }(),
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                            ),
                          ),
                          if (kind == thisDeviceKind()) const Tag('هالجهاز'),
                        ],
                      ),
                    ),
                  Text(
                    'حسابك بيشتغل على موبايل واحد وكمبيوتر واحد بس. لتنقله لجهاز جديد ابعت طلب للدعم.',
                    style: TextStyle(fontSize: 13.5, height: 1.6, color: palette.muted),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(onPressed: () => context.push('/support?kind=device'), child: const Text('طلب نقل جهاز')),
                ],
              ),
            ),
            const SectionLabel('التطبيق'),
            card([
              ListTile(
                leading: NoorIcon(NoorIcons.download, size: 21),
                title: const Text('التنزيلات والمساحة'),
                onTap: () => context.push('/downloads'),
              ),
              ListTile(
                leading: NoorIcon(NoorIcons.help, size: 21),
                title: const Text('الدعم والأسئلة الشائعة'),
                onTap: () => context.push('/support'),
              ),
              ListTile(
                leading: NoorIcon(NoorIcons.file, size: 21),
                title: const Text('النسخة'),
                trailing: Text(
                  '${AppFlavor.current.label}${ref.watch(billingRepositoryProvider).isDemo ? ' · تجريبية' : ''}',
                  style: TextStyle(color: palette.muted),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────── Downloads ─────────────────────────────

class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    final downloads = ref.watch(downloadsProvider);
    final total = downloads.values.fold<int>(0, (a, b) => a + b);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            const PageHeader(
              title: 'التنزيلات',
              subtitle: 'الفيديوهات المنزّلة مشفّرة وبتشتغل من جوّا التطبيق بس، وبتتسكّر إذا خلص اشتراكك.',
            ),
            const SizedBox(height: 16),
            Panel(
              highlight: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    total >= 1024 ? '${(total / 1024).toStringAsFixed(1)} غيغا' : '$total ميغا',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: palette.accentText),
                  ),
                  Text('مستعملة لـ ${downloads.length} فيديو', style: TextStyle(fontSize: 14, color: palette.muted)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (downloads.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'ما في تنزيلات. من أي درس اكبس «نزّل الفيديو» لتشوفه بلا نت.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: palette.muted),
                ),
              )
            else ...[
              for (final e in downloads.entries)
                _DownloadRow(lessonId: e.key, sizeMb: e.value),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => ref.read(downloadsProvider.notifier).clear(),
                child: const Text('امسح كل التنزيلات'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DownloadRow extends ConsumerWidget {
  const _DownloadRow({required this.lessonId, required this.sizeMb});

  final String lessonId;
  final int sizeMb;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    final r = ref.watch(subjectProvider(subjectIdOfLesson(lessonId))).value?.refOf(lessonId);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          NoorIcon(NoorIcons.download, size: 22, color: palette.accentText),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r?.lesson.title ?? lessonId, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                Text('${r?.subject.title ?? ''} · $sizeMb ميغا', style: TextStyle(fontSize: 13, color: palette.muted)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'امسح',
            onPressed: () => ref.read(downloadsProvider.notifier).remove(lessonId),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────── Calculator ─────────────────────────────

/// Guide section 6: average and specializations. Percent per subject with
/// equal weights until the ministry's official method is adopted (item 9).
class CalculatorScreen extends ConsumerStatefulWidget {
  const CalculatorScreen({super.key});

  @override
  ConsumerState<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends ConsumerState<CalculatorScreen> {
  final Map<String, double> _marks = {};

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final subjects = ref.watch(subjectsProvider('full')).value ?? const <Subject>[];
    final table = ref.watch(cutoffsProvider).value ?? const CutoffTable(maxTotal: CutoffTable.defaultMaxTotal, items: []);
    final cutoffs = table.items;
    final target = ref.watch(sessionProvider).profile?.targetSpecialization;
    for (final s in subjects) {
      _marks.putIfAbsent(subjectKeyOfId(s.id), () => 75);
    }
    final average = _marks.isEmpty ? 0.0 : _marks.values.reduce((a, b) => a + b) / _marks.length;
    final total = table.totalOf(average);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            const PageHeader(
              title: 'حاسبة المعدّل',
              subtitle: 'حط علامتك المتوقعة بكل مادة، وشوف التخصصات اللي بتوصلها.',
            ),
            const SizedBox(height: 16),
            Panel(
              highlight: true,
              child: Row(
                children: [
                  ProgressRing(value: average / 100, size: 70),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('مجموعك المتوقع: ${totalLabel(total)}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                        Text('من ${totalLabel(table.maxTotal)} · ${average.toStringAsFixed(1)}٪', style: TextStyle(fontSize: 13, color: palette.muted)),
                        if (target != null)
                          ...cutoffs.where((c) => c.specialization == target).map(
                                (c) => Text(
                                  total >= c.total
                                      ? 'بتوصل $target 👏'
                                      : 'ناقصك ${totalLabel(c.total - total)} علامة لـ $target',
                                  style: TextStyle(fontSize: 14, color: palette.accentText),
                                ),
                              ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SectionLabel('علاماتك المتوقعة'),
            for (final s in subjects)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    SizedBox(width: 110, child: Text(s.title, style: const TextStyle(fontSize: 14.5))),
                    Expanded(
                      child: Slider(
                        value: _marks[subjectKeyOfId(s.id)]!,
                        max: 100,
                        divisions: 100,
                        label: _marks[subjectKeyOfId(s.id)]!.round().toString(),
                        onChanged: (v) => setState(() => _marks[subjectKeyOfId(s.id)] = v),
                      ),
                    ),
                    SizedBox(
                      width: 44,
                      child: Text('${_marks[subjectKeyOfId(s.id)]!.round()}٪', textAlign: TextAlign.end),
                    ),
                  ],
                ),
              ),
            const SectionLabel('التخصصات'),
            for (final c in cutoffs)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(child: Text(c.specialization, style: const TextStyle(fontSize: 15))),
                    Text(totalLabel(c.total), style: TextStyle(fontSize: 13.5, color: palette.muted)),
                    const SizedBox(width: 10),
                    Tag(table.reach(total, c.total).label),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Text(
              'حسب مجاميع القبول للسنة الماضية، والمواد بنفس الوزن لحد ما نعتمد طريقة الوزارة. تقدير، مو ضمان.',
              style: TextStyle(fontSize: 12.5, height: 1.6, color: palette.muted),
            ),
          ],
        ),
      ),
    );
  }
}

String subjectKeyOfId(String subjectId) => subjectId.substring(subjectId.indexOf('-') + 1);
