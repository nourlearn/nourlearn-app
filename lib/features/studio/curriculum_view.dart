import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/exams_state.dart';
import '../../app/learning.dart';
import '../../app/studio_state.dart';
import '../../app/theme.dart';
import '../../domain/content.dart';
import '../../domain/exams.dart';
import '../../domain/studio.dart';
import '../../widgets/segmented.dart';
import '../billing/billing_widgets.dart';

/// Where the teacher is inside «دروس المنهاج»: a track, then a section,
/// then a unit (guide v1.13). All null: the three track cards.
@immutable
class CurriculumPath {
  const CurriculumPath({this.trackId, this.sectionId, this.unitId});

  final String? trackId;
  final String? sectionId;
  final String? unitId;

  bool get isRoot => trackId == null;

  /// One level up.
  CurriculumPath get up => unitId != null
      ? CurriculumPath(trackId: trackId, sectionId: sectionId)
      : sectionId != null
          ? CurriculumPath(trackId: trackId)
          : const CurriculumPath();
}

/// The track names the teacher sees, in the order they teach them.
String trackLabel(TrackKind kind) => switch (kind) {
      TrackKind.foundation => 'التأسيس',
      TrackKind.intensive => 'المكثّفة',
      TrackKind.fullCourse => 'المنهاج',
    };

const _trackOrder = [TrackKind.foundation, TrackKind.intensive, TrackKind.fullCourse];

(IconData, Color, String) _trackLook(TrackKind kind) => switch (kind) {
      TrackKind.foundation => (Icons.foundation_rounded, NoorColors.mint, 'قواعد السنوات السابقة'),
      TrackKind.intensive => (Icons.bolt_rounded, NoorColors.orange, 'مراجعة مركّزة قبل الامتحان'),
      TrackKind.fullCourse => (Icons.menu_book_rounded, NoorColors.blue, 'شرح كامل لكل الدروس'),
    };

/// «دروس المنهاج»: track → section → unit → lessons, with the outline
/// editable at every level (add, rename, move, delete).
class CurriculumView extends ConsumerWidget {
  const CurriculumView({super.key, required this.subjectKey, required this.path, required this.onPath});

  final String subjectKey;
  final CurriculumPath path;
  final ValueChanged<CurriculumPath> onPath;

  static const newSectionLabel = 'قسم جديد';
  static const newUnitLabel = 'وحدة جديدة';
  static const newLessonLabel = 'درس جديد';
  static const newQuestionLabel = 'سؤال لاختبار الوحدة';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tracks = ref.watch(tracksProvider).value ?? const <Track>[];
    if (path.isRoot) return _TrackCards(subjectKey: subjectKey, tracks: tracks, onPath: onPath);
    final track = tracks.where((t) => t.id == path.trackId).firstOrNull;
    final subjectId = '${path.trackId}-$subjectKey';
    return ref.watch(subjectProvider(subjectId)).when(
          loading: () => const AsyncStateView(),
          error: (e, _) => AsyncStateView(error: e),
          data: (subject) {
            if (subject == null) {
              return _Crumbs(trail: [('الدروس', const CurriculumPath())], onPath: onPath, child: _muted(context, 'هذه المادة غير متاحة في هذا المسار.'));
            }
            final trackName = track == null ? subject.title : trackLabel(track.kind);
            final section = subject.sections.where((s) => s.id == path.sectionId).firstOrNull;
            final unit = section?.units.where((u) => u.id == path.unitId).firstOrNull;
            final trail = <(String, CurriculumPath)>[
              ('الدروس', const CurriculumPath()),
              (trackName, CurriculumPath(trackId: path.trackId)),
              if (section != null) (section.title, CurriculumPath(trackId: path.trackId, sectionId: section.id)),
              if (unit != null) (unit.title, path),
            ];
            final Widget body;
            if (section == null) {
              body = _SectionsLevel(subject: subject, onPath: onPath, trackId: path.trackId!);
            } else if (unit == null) {
              body = _UnitsLevel(subject: subject, section: section, onPath: onPath, trackId: path.trackId!);
            } else {
              body = _LessonsLevel(subject: subject, unit: unit);
            }
            return _Crumbs(trail: trail, onPath: onPath, child: body);
          },
        );
  }
}

Widget _muted(BuildContext context, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Text(text, style: TextStyle(fontSize: 14.5, height: 1.7, color: NoorPalette.of(context).muted)),
    );

/// «الدروس › المكثّفة › التحليل»: every step goes back to its level.
class _Crumbs extends StatelessWidget {
  const _Crumbs({required this.trail, required this.onPath, required this.child});

  final List<(String, CurriculumPath)> trail;
  final ValueChanged<CurriculumPath> onPath;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton.filledTonal(
              tooltip: 'رجوع',
              onPressed: () => onPath(trail.length > 1 ? trail[trail.length - 2].$2 : const CurriculumPath()),
              icon: const Icon(Icons.arrow_forward_rounded),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                reverse: true,
                child: Row(
                  children: [
                    for (var i = 0; i < trail.length; i++) ...[
                      if (i > 0) Icon(Icons.chevron_left_rounded, size: 18, color: palette.muted),
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: i == trail.length - 1 ? null : () => onPath(trail[i].$2),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                          child: Text(
                            trail[i].$1,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: i == trail.length - 1 ? FontWeight.w700 : FontWeight.w500,
                              color: i == trail.length - 1 ? null : palette.accentText,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        child,
      ],
    );
  }
}

// ───────────────────────────── Level 0: tracks ─────────────────────────────

class _TrackCards extends ConsumerWidget {
  const _TrackCards({required this.subjectKey, required this.tracks, required this.onPath});

  final String subjectKey;
  final List<Track> tracks;
  final ValueChanged<CurriculumPath> onPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    final ordered = [for (final k in _trackOrder) ...tracks.where((t) => t.kind == k)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('اختر المسار لعرض أقسامه ووحداته ودروسه.', style: TextStyle(fontSize: 14.5, color: palette.muted)),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, box) {
            final perRow = box.maxWidth >= 720 ? 3 : 1;
            const gap = 12.0;
            final w = (box.maxWidth - gap * (perRow - 1)) / perRow;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final t in ordered)
                  SizedBox(width: w, child: _TrackCard(track: t, subjectId: '${t.id}-$subjectKey', onTap: () => onPath(CurriculumPath(trackId: t.id)))),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _TrackCard extends ConsumerWidget {
  const _TrackCard({required this.track, required this.subjectId, required this.onTap});

  final Track track;
  final String subjectId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (icon, color, line) = _trackLook(track.kind);
    final subject = ref.watch(subjectProvider(subjectId));
    final s = subject.value;
    final available = !subject.hasValue || s != null;
    final counts = s == null
        ? (subject.hasValue ? 'غير متاح لهذه المادة' : '…')
        : '${s.sections.length} أقسام · ${s.units.length} وحدات · ${s.lessonCount} درساً';
    return Opacity(
      opacity: available ? 1 : 0.5,
      child: Material(
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: available ? onTap : null,
          child: Ink(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
                colors: [color, Color.lerp(color, NoorColors.violet, 0.45)!],
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(16)),
                  child: Icon(icon, color: Colors.white, size: 30),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(trackLabel(track.kind), style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: Colors.white)),
                      Text(line, style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.9))),
                      const SizedBox(height: 6),
                      Text(counts, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.white)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_left_rounded, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────────── Editing helpers ─────────────────────────────

Future<void> _change(BuildContext context, WidgetRef ref, String subjectId, OutlineChange change) async {
  try {
    await ref.read(contentRepositoryProvider).editOutline(subjectId, change);
    ref.invalidate(subjectProvider);
    ref.invalidate(subjectsProvider);
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذّر الحفظ: $e')));
    }
  }
}

/// Asks for one line of text; null when cancelled or empty.
Future<String?> askForText(BuildContext context, {required String title, String? hint, String initial = '', String action = 'إضافة'}) {
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: c,
        autofocus: true,
        decoration: InputDecoration(hintText: hint),
        onSubmitted: (v) => Navigator.pop(context, v.trim().isEmpty ? null : v.trim()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(
          onPressed: () => Navigator.pop(context, c.text.trim().isEmpty ? null : c.text.trim()),
          child: Text(action),
        ),
      ],
    ),
  );
}

Future<bool> _confirmDelete(BuildContext context, String title, String detail) async {
  final sure = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('حذف «$title»؟'),
      content: Text(detail),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('حذف'),
        ),
      ],
    ),
  );
  return sure == true;
}

/// ⋮ on every section, unit and lesson: rename, move, delete.
class _ItemMenu extends ConsumerWidget {
  const _ItemMenu({required this.subjectId, required this.id, required this.title, required this.kind, required this.deleteDetail, this.first = false, this.last = false});

  final String subjectId;
  final String id;
  final String title;

  /// «القسم», «الوحدة», «الدرس».
  final String kind;
  final String deleteDetail;
  final bool first;
  final bool last;

  static const tooltip = 'خيارات';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<String>(
      tooltip: tooltip,
      icon: const Icon(Icons.more_vert_rounded),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      onSelected: (v) async {
        switch (v) {
          case 'rename':
            final name = await askForText(context, title: 'تغيير اسم $kind', initial: title, action: 'حفظ');
            if (name != null && context.mounted) await _change(context, ref, subjectId, OutlineChange.rename(id, name));
          case 'up':
            await _change(context, ref, subjectId, OutlineChange.move(id, up: true));
          case 'down':
            await _change(context, ref, subjectId, OutlineChange.move(id, up: false));
          case 'delete':
            if (await _confirmDelete(context, title, deleteDetail) && context.mounted) {
              await _change(context, ref, subjectId, OutlineChange.delete(id));
            }
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(value: 'rename', child: ListTile(leading: Icon(Icons.edit_rounded), title: Text('تغيير الاسم'))),
        if (!first) const PopupMenuItem(value: 'up', child: ListTile(leading: Icon(Icons.arrow_upward_rounded), title: Text('نقل للأعلى'))),
        if (!last) const PopupMenuItem(value: 'down', child: ListTile(leading: Icon(Icons.arrow_downward_rounded), title: Text('نقل للأسفل'))),
        PopupMenuItem(
          value: 'delete',
          child: ListTile(
            leading: Icon(Icons.delete_outline_rounded, color: Theme.of(context).colorScheme.error),
            title: Text('حذف', style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        ),
      ],
    );
  }
}

/// One row: number, title, a line under it, an arrow, and ⋮.
class _OutlineTile extends StatelessWidget {
  const _OutlineTile({required this.index, required this.title, required this.subtitle, required this.color, required this.menu, this.onTap, this.tags = const []});

  final int index;
  final String title;
  final String subtitle;
  final Color color;
  final Widget menu;
  final VoidCallback? onTap;
  final List<Widget> tags;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: scheme.surfaceContainer,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: palette.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 4, 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
                  child: Text('$index', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: color)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, height: 1.4)),
                      const SizedBox(height: 2),
                      Text(subtitle, style: TextStyle(fontSize: 12.5, color: palette.muted)),
                      if (tags.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(spacing: 6, runSpacing: 4, children: tags),
                      ],
                    ],
                  ),
                ),
                if (onTap != null) Icon(Icons.chevron_left_rounded, color: palette.muted),
                menu,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        onPressed: onPressed,
        icon: const Icon(Icons.add_rounded),
        label: Text(label),
      );
}

// ───────────────────────────── Level 1: sections ─────────────────────────────

class _SectionsLevel extends ConsumerWidget {
  const _SectionsLevel({required this.subject, required this.onPath, required this.trackId});

  final Subject subject;
  final ValueChanged<CurriculumPath> onPath;
  final String trackId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sections = subject.sections;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (sections.isEmpty) _muted(context, 'لا توجد أقسام بعد. ابدأ بإضافة أول قسم، ثم أضف وحداته.'),
        for (var i = 0; i < sections.length; i++)
          _OutlineTile(
            index: i + 1,
            title: sections[i].title,
            subtitle: '${sections[i].units.length} وحدات · ${sections[i].units.fold<int>(0, (n, u) => n + u.lessons.length)} درساً',
            color: NoorColors.blue,
            onTap: () => onPath(CurriculumPath(trackId: trackId, sectionId: sections[i].id)),
            menu: _ItemMenu(
              subjectId: subject.id,
              id: sections[i].id,
              title: sections[i].title,
              kind: 'القسم',
              first: i == 0,
              last: i == sections.length - 1,
              deleteDetail: 'سيُحذف القسم مع ${sections[i].units.length} وحدات و'
                  '${sections[i].units.fold<int>(0, (n, u) => n + u.lessons.length)} درساً. لا يمكن التراجع.',
            ),
          ),
        const SizedBox(height: 4),
        _AddButton(
          label: CurriculumView.newSectionLabel,
          onPressed: () async {
            final name = await askForText(context, title: CurriculumView.newSectionLabel, hint: 'مثال: التحليل');
            if (name != null && context.mounted) await _change(context, ref, subject.id, OutlineChange.addSection(name));
          },
        ),
      ],
    );
  }
}

// ───────────────────────────── Level 2: units ─────────────────────────────

class _UnitsLevel extends ConsumerWidget {
  const _UnitsLevel({required this.subject, required this.section, required this.onPath, required this.trackId});

  final Subject subject;
  final Section section;
  final ValueChanged<CurriculumPath> onPath;
  final String trackId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final units = section.units;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (units.isEmpty) _muted(context, 'لا توجد وحدات في هذا القسم بعد.'),
        for (var i = 0; i < units.length; i++)
          _OutlineTile(
            index: i + 1,
            title: units[i].title,
            subtitle: '${units[i].lessons.length} دروس · '
                '${units[i].lessons.where((l) => (l.videoId ?? '').isNotEmpty).length} منها بفيديو',
            color: NoorColors.violet,
            onTap: () => onPath(CurriculumPath(trackId: trackId, sectionId: section.id, unitId: units[i].id)),
            menu: _ItemMenu(
              subjectId: subject.id,
              id: units[i].id,
              title: units[i].title,
              kind: 'الوحدة',
              first: i == 0,
              last: i == units.length - 1,
              deleteDetail: 'ستُحذف الوحدة مع ${units[i].lessons.length} دروس. لا يمكن التراجع.',
            ),
          ),
        const SizedBox(height: 4),
        _AddButton(
          label: CurriculumView.newUnitLabel,
          onPressed: () async {
            final name = await askForText(context, title: 'وحدة جديدة في «${section.title}»', hint: 'مثال: النهايات والاستمرار');
            if (name != null && context.mounted) await _change(context, ref, subject.id, OutlineChange.addUnit(section.id, name));
          },
        ),
      ],
    );
  }
}

// ───────────────────────────── Level 3: lessons ─────────────────────────────

class _LessonsLevel extends ConsumerWidget {
  const _LessonsLevel({required this.subject, required this.unit});

  final Subject subject;
  final Unit unit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    final lessons = unit.lessons;
    final quizzes = ref.watch(quizzesForSubjectProvider(subject.id)).value ?? const <Quiz>[];
    final questions = quizzes.where((q) => q.unitId == unit.id).fold<int>(0, (n, q) => n + q.questions.length);
    final inReview = (ref.watch(submissionsForSubjectProvider(subject.id)).value ?? const <Submission>[])
        .where((s) => s.status != ReviewStatus.approved && (s.lesson?.unitId == unit.id || s.question?.unitId == unit.id))
        .toList();
    final unitQuery = Uri.encodeQueryComponent(unit.id);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                onPressed: () => context.push('/studio/lesson/${subject.id}?unit=$unitQuery'),
                icon: const Icon(Icons.video_call_rounded),
                label: const Text(CurriculumView.newLessonLabel),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                onPressed: () => context.push('/studio/question/${subject.id}?unit=$unitQuery'),
                icon: const Icon(Icons.quiz_rounded),
                label: const Text(CurriculumView.newQuestionLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Panel(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(Icons.fact_check_rounded, color: palette.accentText),
              const SizedBox(width: 10),
              Expanded(child: Text('اختبار الوحدة: $questions سؤالاً منشوراً', style: const TextStyle(fontSize: 14.5))),
            ],
          ),
        ),
        const SectionLabel('الدروس'),
        if (lessons.isEmpty) _muted(context, 'لا توجد دروس في هذه الوحدة بعد. أضف أول درس مع الفيديو والملفات.'),
        for (var i = 0; i < lessons.length; i++)
          _OutlineTile(
            index: i + 1,
            title: lessons[i].title,
            subtitle: '${lessons[i].minutes} دقيقة · ${lessons[i].attachments.length} ملفات',
            color: NoorColors.mint,
            tags: [
              (lessons[i].videoId ?? '').isNotEmpty
                  ? Tag('فيديو ✓', color: palette.success)
                  : Tag('بلا فيديو', color: Theme.of(context).colorScheme.error),
              if (lessons[i].isFree) Tag('مجاني', color: NoorColors.sky),
            ],
            menu: _ItemMenu(
              subjectId: subject.id,
              id: lessons[i].id,
              title: lessons[i].title,
              kind: 'الدرس',
              first: i == 0,
              last: i == lessons.length - 1,
              deleteDetail: 'سيُحذف الدرس من الوحدة ولن يراه الطلاب. لا يمكن التراجع.',
            ),
          ),
        if (inReview.isNotEmpty) ...[
          const SectionLabel('قيد المراجعة'),
          for (final s in inReview)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Panel(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Tag(s.kind.label, color: palette.muted),
                    const SizedBox(width: 8),
                    Expanded(child: Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
                    Tag(s.status.label,
                        color: s.status == ReviewStatus.rejected ? Theme.of(context).colorScheme.error : palette.warm),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}
