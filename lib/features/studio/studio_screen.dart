import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/learning.dart';
import '../../app/studio_state.dart';
import '../../app/support_state.dart';
import '../../app/theme.dart';
import '../../domain/billing.dart';
import '../../domain/content.dart';
import '../../domain/studio.dart';
import '../../domain/support.dart';
import '../../widgets/math_keys.dart';
import '../../widgets/noor_fields.dart';
import '../../widgets/segmented.dart';
import '../billing/billing_widgets.dart';
import '../admin/staff_menu.dart';
import '../admin/staff_shell.dart';
import 'brain_screen.dart';
import 'curriculum_view.dart';
import 'studio_overview.dart';

/// The teacher's dashboard (guide v1.13): four groups on the bottom bar —
/// home, the lessons (foundation, intensive, full course), the smart tutor's
/// knowledge, and the students.
class StudioScreen extends ConsumerStatefulWidget {
  const StudioScreen({super.key});

  static const newLessonLabel = CurriculumView.newLessonLabel;
  static const newSectionLabel = CurriculumView.newSectionLabel;
  static const newUnitLabel = CurriculumView.newUnitLabel;

  static const home = 'الرئيسية';
  static const lessons = 'دروس المنهاج';
  static const knowledge = 'المعرفة';
  static const notes = 'الشروحات';
  static const style = 'الأسلوب';
  static const voice = 'الصوت';
  static const generated = 'التمارين المولّدة';
  static const forwarded = 'أسئلة الطلاب';
  static const announcements = 'الإعلانات';
  static const stats = 'أرقامي';

  static const groups = [
    StaffGroup('الرئيسية', Icons.home_rounded, [home]),
    StaffGroup('الدروس', Icons.video_library_rounded, [lessons]),
    StaffGroup('المدرس الذكي', Icons.auto_awesome_rounded, [knowledge, notes, style, voice, generated], color: NoorColors.violet),
    StaffGroup('طلابي', Icons.groups_rounded, [forwarded, announcements, stats], color: NoorColors.mint),
  ];

  static const icons = <String, IconData>{
    home: Icons.home_rounded,
    lessons: Icons.video_library_rounded,
    knowledge: Icons.photo_library_rounded,
    notes: Icons.auto_stories_rounded,
    style: Icons.record_voice_over_rounded,
    voice: Icons.mic_rounded,
    generated: Icons.auto_awesome_rounded,
    forwarded: Icons.forum_rounded,
    announcements: Icons.campaign_rounded,
    stats: Icons.insights_rounded,
  };

  @override
  ConsumerState<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends ConsumerState<StudioScreen> {
  String _tab = StudioScreen.home;
  CurriculumPath _path = const CurriculumPath();

  void _open(String tab) => setState(() {
        if (tab == StudioScreen.lessons && _tab == StudioScreen.lessons) _path = const CurriculumPath();
        _tab = tab;
      });

  void _setPath(CurriculumPath p) {
    if (p.trackId != null) {
      final key = subjectKeyOf(ref.read(studioSubjectProvider));
      ref.read(studioSubjectProvider.notifier).set('${p.trackId}-$key');
    }
    setState(() => _path = p);
  }

  /// Admins (and the demo) pick which subject they look at.
  Future<void> _pickSubject(List<Subject> subjects) async {
    final current = subjectKeyOf(ref.read(studioSubjectProvider));
    final picked = await showModalBottomSheet<Subject>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('اختر المادة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            ),
            for (final s in subjects)
              ListTile(
                leading: CircleAvatar(child: Text(s.glyph)),
                title: Text(s.title),
                trailing: subjectKeyOf(s.id) == current ? const Icon(Icons.check_rounded) : null,
                onTap: () => Navigator.pop(context, s),
              ),
          ],
        ),
      ),
    );
    if (picked == null) return;
    final track = ref.read(studioSubjectProvider).split('-').first;
    ref.read(studioSubjectProvider.notifier).set('$track-${subjectKeyOf(picked.id)}');
    setState(() => _path = const CurriculumPath());
  }

  Widget _body(Subject subject) {
    final key = subjectKeyOf(subject.id);
    return switch (_tab) {
      StudioScreen.lessons => CurriculumView(subjectKey: key, path: _path, onPath: _setPath),
      StudioScreen.knowledge => const BrainScreen(section: 0),
      StudioScreen.notes => const BrainScreen(section: 1),
      StudioScreen.style => const BrainScreen(section: 2),
      StudioScreen.voice => const BrainScreen(section: 3),
      StudioScreen.generated => const BrainScreen(section: 4),
      StudioScreen.forwarded => _ForwardedTab(subject: subject),
      StudioScreen.announcements => _AnnouncementsTab(subject: subject),
      StudioScreen.stats => _StatsTab(subjectKey: key),
      _ => TeacherOverview(subject: subject, onOpen: _open),
    };
  }

  @override
  Widget build(BuildContext context) {
    final subjectId = ref.watch(studioSubjectProvider);
    final key = subjectKeyOf(subjectId);
    final teacherKey = ref.watch(teacherKeyProvider);
    final all = ref.watch(subjectsProvider('intensive')).value ?? const <Subject>[];
    // A teacher sees only their own subject; the admin (and the demo) all.
    final choices = teacherKey == null ? all : const <Subject>[];
    final loaded = ref.watch(subjectProvider(subjectId));
    final subject = loaded.value;

    final badges = <String, int>{
      StudioScreen.forwarded:
          (ref.watch(forwardedForSubjectProvider(key)).value ?? const <ForwardedQuestion>[]).where((q) => !q.answered).length,
      StudioScreen.lessons: (ref.watch(submissionsForSubjectProvider(subjectId)).value ?? const <Submission>[])
          .where((s) => s.status == ReviewStatus.rejected)
          .length,
    };

    final Widget content;
    if (subject != null) {
      content = _body(subject);
    } else if (loaded.hasValue) {
      // This subject has no course in the chosen track: go back to the start.
      content = CurriculumView(subjectKey: key, path: const CurriculumPath(), onPath: (p) {
        _setPath(p);
        setState(() => _tab = StudioScreen.lessons);
      });
    } else {
      content = const AsyncStateView();
    }

    final subjectTitle = subject?.title ?? '';
    return StaffShell(
      groups: StudioScreen.groups,
      icons: StudioScreen.icons,
      current: _tab,
      onOpen: _open,
      badges: badges,
      innerDepth: _tab == StudioScreen.lessons && !_path.isRoot,
      onInnerBack: () => setState(() => _path = _path.up),
      sideTop: subjectTitle.isEmpty
          ? null
          : _SubjectChip(title: subjectTitle, onTap: choices.length > 1 ? () => _pickSubject(choices) : null),
      menu: [
        StaffMenuItem(Icons.account_tree_rounded, 'هيكل المادة', () => setState(() {
              _tab = StudioScreen.lessons;
              _path = const CurriculumPath();
            })),
        if (choices.length > 1) StaffMenuItem(Icons.swap_horiz_rounded, 'تغيير المادة', () => _pickSubject(choices)),
      ],
      body: KeyedSubtree(key: ValueKey('$_tab/$key'), child: content),
    );
  }
}

/// The subject on the computer side bar; admins tap it to switch.
class _SubjectChip extends StatelessWidget {
  const _SubjectChip({required this.title, this.onTap});

  final String title;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    return Material(
      color: NoorColors.blue.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(Icons.menu_book_rounded, size: 20, color: palette.accentText),
              const SizedBox(width: 10),
              Expanded(child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
              if (onTap != null) Icon(Icons.swap_horiz_rounded, size: 18, color: palette.muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// The teacher's own submissions of one kind, with their review status.
class _MySubmissions extends ConsumerWidget {
  const _MySubmissions({required this.subjectId, required this.kind, required this.empty});

  final String subjectId;
  final SubmissionKind kind;
  final String empty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    return ref.watch(submissionsForSubjectProvider(subjectId)).when(
          loading: () => const AsyncStateView(),
          error: (e, _) => AsyncStateView(error: e),
          data: (all) {
            final mine = all.where((s) => s.kind == kind).toList();
            if (mine.isEmpty) return Text(empty, style: TextStyle(fontSize: 14, color: palette.muted));
            return Column(
              children: [
                for (final s in mine)
                  Padding(padding: const EdgeInsets.only(bottom: 10), child: SubmissionTile(submission: s)),
              ],
            );
          },
        );
  }
}

/// One submission; the admin passes [actions] for approve/reject.
class SubmissionTile extends StatelessWidget {
  const SubmissionTile({super.key, required this.submission, this.actions, this.showAuthor = false});

  final Submission submission;
  final Widget? actions;
  final bool showAuthor;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final s = submission;
    final color = statusColor(
      context,
      switch (s.status) {
        ReviewStatus.pending => PaymentStatus.pending,
        ReviewStatus.approved => PaymentStatus.approved,
        ReviewStatus.rejected => PaymentStatus.rejected,
      },
    );
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Tag(s.kind.label, color: palette.muted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  showAuthor ? '${s.authorName} · ${shortDate(s.createdAt)}' : shortDate(s.createdAt),
                  style: TextStyle(fontSize: 12.5, color: palette.muted),
                ),
              ),
              Tag(s.status.label, color: color),
            ],
          ),
          const SizedBox(height: 8),
          Text(s.title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, height: 1.5)),
          const SizedBox(height: 4),
          Text(s.detail, style: TextStyle(fontSize: 13.5, height: 1.6, color: palette.muted)),
          if (s.kind == SubmissionKind.lesson && s.lesson!.publishAt != null)
            Text('موعد النشر: ${shortDate(s.lesson!.publishAt!)}', style: TextStyle(fontSize: 13.5, color: palette.accentText)),
          if (s.reviewNote != null && s.reviewNote!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('ملاحظة الإدارة: ${s.reviewNote}', style: TextStyle(fontSize: 13.5, color: color)),
            ),
          if (actions != null) ...[const SizedBox(height: 12), actions!],
        ],
      ),
    );
  }
}

class _ForwardedTab extends ConsumerWidget {
  const _ForwardedTab({required this.subject});

  final Subject subject;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'أسئلة لم يُجب عنها المدرس الذكي جيداً، أو أراد الطالب أن يسألك أنت.',
          style: TextStyle(fontSize: 14, height: 1.6, color: palette.muted),
        ),
        const SizedBox(height: 12),
        ref.watch(forwardedForSubjectProvider(subjectKeyOf(subject.id))).when(
              loading: () => const AsyncStateView(),
              error: (e, _) => AsyncStateView(error: e),
              data: (questions) => questions.isEmpty
                  ? Text('لا توجد أسئلة محوّلة.', style: TextStyle(fontSize: 14, color: palette.muted))
                  : Column(
                      children: [
                        for (final q in [...questions.where((q) => !q.answered), ...questions.where((q) => q.answered)])
                          Padding(padding: const EdgeInsets.only(bottom: 10), child: ForwardedTile(question: q)),
                      ],
                    ),
            ),
      ],
    );
  }
}

class _AnnouncementsTab extends ConsumerWidget {
  const _AnnouncementsTab({required this.subject});

  final Subject subject;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: () => context.push('/studio/announce/${subject.id}'),
          icon: const Icon(Icons.campaign_rounded),
          label: const Text('إعلان لطلاب المادة'),
        ),
        const SectionLabel('إعلاناتي'),
        _MySubmissions(subjectId: subject.id, kind: SubmissionKind.announcement, empty: 'لا توجد إعلانات.'),
      ],
    );
  }
}

class ForwardedTile extends ConsumerStatefulWidget {
  const ForwardedTile({super.key, required this.question});

  final ForwardedQuestion question;

  @override
  ConsumerState<ForwardedTile> createState() => _ForwardedTileState();
}

class _ForwardedTileState extends ConsumerState<ForwardedTile> {
  final _answer = TextEditingController();
  bool _sending = false;
  bool _published = false;

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_answer.text.trim().isEmpty) return;
    setState(() => _sending = true);
    await ref.read(studioRepositoryProvider).answerForwarded(widget.question.id, _answer.text.trim());
    ref.invalidate(forwardedForSubjectProvider);
    ref.invalidate(myForwardedProvider);
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final q = widget.question;
    return Panel(
      highlight: !q.answered,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${q.studentName} · ${shortDate(q.askedAt)}', style: TextStyle(fontSize: 12.5, color: palette.muted)),
          const SizedBox(height: 6),
          Text(q.text, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, height: 1.5)),
          const SizedBox(height: 10),
          if (q.answered) ...[
            Text('إجابتك: ${q.answer}', style: TextStyle(fontSize: 14.5, height: 1.6, color: palette.accentText)),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: _published
                    ? null
                    : () async {
                        final subject = ref.read(subjectProvider(q.subjectId)).value;
                        await ref.read(supportRepositoryProvider).publishFaq(
                              FaqEntry(question: q.text, answer: q.answer!, subjectTitle: subject?.title),
                            );
                        ref.invalidate(faqsProvider);
                        if (mounted) setState(() => _published = true);
                      },
                child: Text(_published ? 'أُضيف إلى الأسئلة الشائعة ✓' : 'انشر في الأسئلة الشائعة'),
              ),
            ),
          ]
          else ...[
            NoorTextField(label: 'إجابتك', controller: _answer, maxLines: 4),
            if (hasMathKeys(subjectKeyOf(widget.question.subjectId))) ...[
              const SizedBox(height: 8),
              MathKeysBar(controller: _answer, subjectKey: subjectKeyOf(widget.question.subjectId)),
            ],
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: SizedBox(
                width: 120,
                child: FilledButton(onPressed: _sending ? null : _send, child: const Text('أرسل')),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatsTab extends ConsumerWidget {
  const _StatsTab({required this.subjectKey});

  final String subjectKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    return ref.watch(teacherStatsProvider(subjectKey)).when(
          loading: () => const AsyncStateView(),
          error: (e, _) => AsyncStateView(error: e),
          data: (st) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: StatTile(value: '${st.subscribers}', label: 'مشترك في مادتك')),
                  const SizedBox(width: 10),
                  Expanded(child: StatTile(value: '${st.lessonViews}', label: 'مشاهدة هذا الشهر')),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: StatTile(value: '${st.averageQuizPercent}٪', label: 'متوسط الاختبارات')),
                  const SizedBox(width: 10),
                  Expanded(child: StatTile(value: formatSyp(st.monthIncomeSyp), label: 'حصتك هذا الشهر (${st.sharePercent}٪)')),
                ],
              ),
              const SectionLabel('أكثر الأسئلة للمدرس الذكي'),
              for (final q in st.topQuestions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text('• $q', style: const TextStyle(fontSize: 14.5, height: 1.5)),
                ),
              const SizedBox(height: 8),
              Text('أرقام تجريبية إلى حين ربط الخادم.', style: TextStyle(fontSize: 12.5, color: palette.muted)),
            ],
          ),
        );
  }
}

class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: palette.accentText)),
          ),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 13, color: palette.muted)),
        ],
      ),
    );
  }
}

/// A plain row: title (and subtitle) on one side, a small value on the other.
class InfoLine extends StatelessWidget {
  const InfoLine({super.key, required this.title, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                if (subtitle != null) Text(subtitle!, style: TextStyle(fontSize: 12.5, color: palette.muted)),
              ],
            ),
          ),
          if (trailing != null) Text(trailing!, style: TextStyle(fontSize: 13, color: palette.muted)),
        ],
      ),
    );
  }
}
