import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/learning.dart';
import '../../app/theme.dart';
import '../../domain/content.dart';
import '../../widgets/form_page.dart';
import '../../widgets/noor_icon.dart';
import '../../widgets/progress.dart';
import '../../widgets/segmented.dart';
import 'locked_sheet.dart';

/// One subject: progress, then its sections, units and lessons.
class SubjectScreen extends ConsumerStatefulWidget {
  const SubjectScreen({super.key, required this.subjectId});

  final String subjectId;

  @override
  ConsumerState<SubjectScreen> createState() => _SubjectScreenState();
}

class _SubjectScreenState extends ConsumerState<SubjectScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final subject = ref.watch(subjectProvider(widget.subjectId));
    return Scaffold(
      body: SafeArea(
        child: subject.when(
          loading: () => const AsyncStateView(),
          error: (e, _) => AsyncStateView(error: e),
          data: (s) => s == null ? const AsyncStateView(error: 'not found') : _body(s),
        ),
      ),
    );
  }

  Widget _body(Subject subject) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    final progress = ref.watch(progressProvider);
    final subscribed = ref.watch(subscriptionAccessProvider);
    final ratio = progress.ratioFor(subject);
    final refs = subject.lessonRefs;
    LessonRef? current;
    for (final r in refs) {
      if (!progress.isDone(r.lesson.id)) {
        current = r;
        break;
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        Row(
          children: [
            const NoorBackButton(),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(subject.title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
                  Text(subject.teacherName, style: TextStyle(fontSize: 13, color: palette.muted)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: scheme.surfaceContainer,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: palette.border),
          ),
          child: Row(
            children: [
              ProgressRing(value: ratio),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('تقدّمك بالمادة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Text(
                      '${subject.lessonCount} درس · ${subject.fileCount} ملف',
                      style: TextStyle(fontSize: 13, color: palette.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        NoorSegmented(
          items: const [
            SegmentItem('الدروس', icon: NoorIcons.books),
            SegmentItem('الاختبارات', icon: NoorIcons.exam),
            SegmentItem('الملفات', icon: NoorIcons.file),
          ],
          index: _tab,
          onChanged: (i) => setState(() => _tab = i),
        ),
        const SizedBox(height: 18),
        if (_tab == 0)
          for (final section in subject.sections) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 10, top: 4),
              child: Text(section.title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: palette.accentText)),
            ),
            for (final unit in section.units)
              _UnitCard(
                subject: subject,
                unit: unit,
                currentLessonId: current?.lesson.id,
                subscribed: subscribed,
                startExpanded: unit.lessons.any((l) => l.id == current?.lesson.id),
              ),
          ]
        else if (_tab == 1)
          Padding(
            padding: const EdgeInsets.all(28),
            child: Text(
              'اختبار لكل وحدة ونماذج امتحانية، نازلين بالجزء الجاي.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, height: 1.7, color: palette.muted),
            ),
          )
        else
          for (final r in refs)
            for (final a in r.lesson.attachments)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(color: scheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(12)),
                  alignment: Alignment.center,
                  child: NoorIcon(NoorIcons.file, size: 21, color: palette.accentText),
                ),
                title: Text(a.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                subtitle: Text('${r.lesson.title} · PDF · ${a.sizeLabel}', style: TextStyle(fontSize: 12.5, color: palette.muted)),
                trailing: NoorIcon(NoorIcons.download, size: 20, color: palette.muted),
                onTap: () => openLesson(context, ref, r, subscribed: subscribed),
              ),
      ],
    );
  }
}

/// Opens a lesson, or explains the subscription when it is locked.
void openLesson(BuildContext context, WidgetRef ref, LessonRef r, {required bool subscribed}) {
  if (canOpenLesson(r.lesson, subscribed: subscribed)) {
    context.push('/lesson/${r.subject.id}/${r.lesson.id}');
  } else {
    showLockedSheet(context, ref);
  }
}

class _UnitCard extends ConsumerWidget {
  const _UnitCard({
    required this.subject,
    required this.unit,
    required this.currentLessonId,
    required this.subscribed,
    required this.startExpanded,
  });

  final Subject subject;
  final Unit unit;
  final String? currentLessonId;
  final bool subscribed;
  final bool startExpanded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    final progress = ref.watch(progressProvider);
    final done = unit.lessons.where((l) => progress.isDone(l.id)).length;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: scheme.surfaceContainer,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: palette.border),
        ),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: startExpanded,
            tilePadding: const EdgeInsets.symmetric(horizontal: 16),
            childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            title: Text(unit.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            subtitle: Text('$done من ${unit.lessons.length} دروس', style: TextStyle(fontSize: 12.5, color: palette.muted)),
            children: [
              for (var i = 0; i < unit.lessons.length; i++)
                _LessonRow(
                  index: i + 1,
                  lesson: unit.lessons[i],
                  done: progress.isDone(unit.lessons[i].id),
                  current: unit.lessons[i].id == currentLessonId,
                  locked: !canOpenLesson(unit.lessons[i], subscribed: subscribed),
                  onTap: () => openLesson(
                    context,
                    ref,
                    subject.refOf(unit.lessons[i].id)!,
                    subscribed: subscribed,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LessonRow extends StatelessWidget {
  const _LessonRow({
    required this.index,
    required this.lesson,
    required this.done,
    required this.current,
    required this.locked,
    required this.onTap,
  });

  final int index;
  final Lesson lesson;
  final bool done;
  final bool current;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);

    final Widget badge;
    if (done) {
      badge = CircleAvatar(
        radius: 18,
        backgroundColor: scheme.primary.withValues(alpha: 0.16),
        child: NoorIcon(NoorIcons.check, size: 22, color: palette.accentText, fillOpacity: 0),
      );
    } else if (locked) {
      badge = Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: palette.border)),
        alignment: Alignment.center,
        child: NoorIcon(NoorIcons.lock, size: 18, color: palette.muted, fillOpacity: 0.2),
      );
    } else {
      badge = Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: current ? scheme.primary : null,
          border: current ? null : Border.all(color: palette.border),
        ),
        alignment: Alignment.center,
        child: Text(
          '$index',
          style: TextStyle(fontWeight: FontWeight.w700, color: current ? scheme.onPrimary : palette.muted),
        ),
      );
    }

    final Widget trailing;
    if (current && !locked) {
      trailing = Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: scheme.primary.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(8)),
        child: Text('كمّل', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: palette.accentText)),
      );
    } else if (lesson.isFree && locked == false && !done) {
      trailing = Text('مجاني', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: palette.accentText));
    } else {
      trailing = Text('${lesson.minutes} د', style: TextStyle(fontSize: 12.5, color: palette.muted));
    }

    return Material(
      color: current ? scheme.surfaceContainerHigh : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Row(
            children: [
              badge,
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  lesson.title,
                  style: TextStyle(fontSize: 15, fontWeight: current ? FontWeight.w700 : FontWeight.w500),
                ),
              ),
              const SizedBox(width: 8),
              trailing,
            ],
          ),
        ),
      ),
    );
  }
}
