import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/brain_notes_state.dart';
import '../../app/exams_state.dart';
import '../../app/learning.dart';
import '../../app/staff_state.dart';
import '../../app/studio_state.dart';
import '../../app/theme.dart';
import '../../data/studio/brain_notes.dart';
import '../../domain/content.dart';
import '../../domain/exams.dart';
import '../../domain/studio.dart';
import '../admin/dashboard_widgets.dart';
import '../admin/staff_shell.dart';
import '../billing/billing_widgets.dart';

/// The teacher dashboard's first page (guide v1.13): the teacher's photo and
/// name, the subject at a glance, what is waiting, readiness and shortcuts.
class TeacherOverview extends ConsumerWidget {
  const TeacherOverview({super.key, required this.subject, required this.onOpen});

  final Subject subject;

  /// Opens another section of the dashboard by its name (StudioScreen.tabs).
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    final key = subjectKeyOf(subject.id);
    final name = firstNameOf(ref.watch(staffDisplayNameProvider));
    final submissions = ref.watch(submissionsForSubjectProvider(subject.id)).value ?? const <Submission>[];
    final forwarded = ref.watch(forwardedForSubjectProvider(key)).value ?? const <ForwardedQuestion>[];
    final quizzes = ref.watch(quizzesForSubjectProvider(subject.id)).value ?? const <Quiz>[];
    final notes = ref.watch(brainNotesProvider(key)).value ?? const <BrainNote>[];

    final lessons = subject.lessons.toList();
    final withVideo = lessons.where((l) => (l.videoId ?? '').trim().isNotEmpty).length;
    final pending = submissions.where((s) => s.status == ReviewStatus.pending).length;
    final rejected = submissions.where((s) => s.status == ReviewStatus.rejected).toList();
    final unanswered = forwarded.where((q) => !q.answered).length;
    final questions = quizzes.fold<int>(0, (n, q) => n + q.questions.length);

    final kpis = [
      DashKpi('${lessons.length}', 'درساً في المادة', Icons.play_lesson_rounded, NoorColors.blue, 'دروس المنهاج'),
      DashKpi('$pending', 'بانتظار موافقة الإدارة', Icons.hourglass_top_rounded, NoorColors.sky, 'دروس المنهاج'),
      DashKpi('${rejected.length}', 'أُعيدت للتعديل', Icons.undo_rounded, NoorColors.orange, 'دروس المنهاج',
          alert: rejected.isNotEmpty),
      DashKpi('$questions', 'سؤالاً في بنك الأسئلة', Icons.quiz_rounded, NoorColors.violet, 'دروس المنهاج'),
      DashKpi('$unanswered', 'سؤال طالب دون إجابة', Icons.mark_chat_unread_rounded, NoorColors.red, 'أسئلة الطلاب',
          alert: unanswered > 0),
      DashKpi('${notes.length}', 'شرحاً للمدرس الذكي', Icons.auto_stories_rounded, NoorColors.mint, 'الشروحات'),
    ];

    final todo = <(String, IconData, String)>[
      for (final r in rejected.take(3))
        ('«${r.title}» أُعيد للتعديل${(r.reviewNote ?? '').isEmpty ? '' : ': ${r.reviewNote}'}', Icons.edit_note_rounded, 'دروس المنهاج'),
      if (unanswered > 0) ('$unanswered من الطلاب بانتظار إجابتك', Icons.mark_chat_unread_rounded, 'أسئلة الطلاب'),
      if (lessons.isNotEmpty && withVideo < lessons.length)
        ('${lessons.length - withVideo} درساً ما زال دون فيديو', Icons.videocam_off_rounded, 'دروس المنهاج'),
      if (notes.length < 10) ('كتبت ${notes.length} شروحات من 10 على الأقل للمدرس الذكي', Icons.auto_stories_rounded, 'الشروحات'),
    ];

    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 860;
        final perRow = box.maxWidth >= 560 ? 3 : 2;
        const gap = 12.0;
        final tileWidth = (box.maxWidth - gap * (perRow - 1)) / perRow;

        final attention = DashCard(
          title: 'بحاجة إلى انتباهك',
          icon: Icons.notifications_active_rounded,
          child: todo.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle_rounded, color: palette.success),
                      const SizedBox(width: 10),
                      const Expanded(child: Text('كل شيء على ما يرام، لا يوجد ما ينتظرك.', style: TextStyle(fontSize: 15))),
                    ],
                  ),
                )
              : Column(
                  children: [
                    for (final t in todo)
                      Material(
                        type: MaterialType.transparency,
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(t.$2, color: palette.warm),
                          title: Text(t.$1, style: const TextStyle(fontSize: 14.5)),
                          trailing: Icon(Icons.chevron_left_rounded, color: palette.muted),
                          onTap: () => onOpen(t.$3),
                        ),
                      ),
                  ],
                ),
        );

        final readiness = DashCard(
          title: 'جاهزية المادة',
          icon: Icons.fact_check_rounded,
          child: subject.units.isEmpty
              ? dashMuted(context, 'لا توجد وحدات بعد. ابدأ ببناء هيكل المادة من «دروس المنهاج».')
              : Column(
                  children: [
                    for (final u in subject.units)
                      DashShareBar(
                        label: '${u.title} · ${u.lessons.length} دروس',
                        value: u.lessons.where((l) => (l.videoId ?? '').trim().isNotEmpty).length,
                        total: u.lessons.length,
                        color: NoorColors.blue,
                      ),
                    const SizedBox(height: 4),
                    Text('الشريط: الدروس التي لها فيديو', style: TextStyle(fontSize: 12, color: palette.muted)),
                  ],
                ),
        );

        final recent = DashCard(
          title: 'آخر ما أرسلته',
          icon: Icons.outbox_rounded,
          child: submissions.isEmpty
              ? dashMuted(context, 'لم ترسل شيئاً إلى الإدارة بعد.')
              : Column(
                  children: [
                    for (final s in submissions.take(5))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Tag(s.kind.label, color: palette.muted),
                            const SizedBox(width: 8),
                            Expanded(child: Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
                            const SizedBox(width: 8),
                            Tag(s.status.label, color: switch (s.status) {
                              ReviewStatus.pending => palette.warm,
                              ReviewStatus.approved => palette.success,
                              ReviewStatus.rejected => Theme.of(context).colorScheme.error,
                            }),
                          ],
                        ),
                      ),
                  ],
                ),
        );

        final shortcuts = DashCard(
          title: 'اختصارات',
          icon: Icons.bolt_rounded,
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              DashShortcut(
                icon: Icons.add_rounded,
                label: 'درس جديد',
                onTap: subject.units.isEmpty ? () => onOpen('دروس المنهاج') : () => context.push('/studio/lesson/${subject.id}'),
              ),
              DashShortcut(icon: Icons.quiz_rounded, label: 'سؤال جديد', onTap: () => context.push('/studio/question/${subject.id}')),
              DashShortcut(icon: Icons.auto_stories_rounded, label: 'شرح جديد', onTap: () => onOpen('الشروحات')),
              DashShortcut(icon: Icons.campaign_rounded, label: 'إعلان لطلابي', onTap: () => context.push('/studio/announce/${subject.id}')),
            ],
          ),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StaffGreeting(
              title: name.isEmpty ? 'أهلاً بك 👋' : 'أهلاً أستاذ $name 👋',
              subtitle: '${subject.title} · ${subject.lessonCount} درساً · ${subject.units.length} وحدات',
              trailing: IconButton.filledTonal(
                tooltip: 'تحديث',
                onPressed: () {
                  ref.invalidate(submissionsForSubjectProvider(subject.id));
                  ref.invalidate(forwardedForSubjectProvider(key));
                  ref.invalidate(quizzesForSubjectProvider(subject.id));
                  ref.invalidate(brainNotesProvider(key));
                  ref.invalidate(subjectProvider(subject.id));
                },
                icon: const Icon(Icons.refresh_rounded),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final k in kpis) SizedBox(width: tileWidth, child: DashKpiTile(data: k, onTap: () => onOpen(k.section))),
              ],
            ),
            const SizedBox(height: 16),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: Column(children: [readiness, const SizedBox(height: gap), recent])),
                  const SizedBox(width: gap),
                  Expanded(flex: 2, child: Column(children: [attention, const SizedBox(height: gap), shortcuts])),
                ],
              )
            else ...[
              attention,
              const SizedBox(height: gap),
              readiness,
              const SizedBox(height: gap),
              recent,
              const SizedBox(height: gap),
              shortcuts,
            ],
          ],
        );
      },
    );
  }
}
