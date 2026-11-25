import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/backend.dart';
import '../../app/exams_state.dart';
import '../../app/learning.dart';
import '../../app/studio_state.dart';
import '../../app/support_state.dart';
import '../../app/theme.dart';
import '../../domain/billing.dart';
import '../../domain/content.dart';
import '../../domain/studio.dart';
import '../../domain/support.dart';
import '../../widgets/action_card.dart';
import '../../widgets/math_keys.dart';
import '../../widgets/noor_fields.dart';
import '../../widgets/noor_icon.dart';
import '../../widgets/segmented.dart';
import '../billing/billing_widgets.dart';
import '../admin/staff_menu.dart';

/// Guide section 12, teacher: my subject's content, question bank, the
/// questions students forwarded, announcements and my numbers.
class StudioScreen extends ConsumerStatefulWidget {
  const StudioScreen({super.key});

  static const newLessonLabel = 'درس جديد';
  static const newQuestionLabel = 'سؤال جديد';
  static const newSectionLabel = 'قسم جديد';
  static const newUnitLabel = 'وحدة';

  @override
  ConsumerState<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends ConsumerState<StudioScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final subjectId = ref.watch(studioSubjectProvider);
    final trackId = subjectId.substring(0, subjectId.indexOf('-'));
    final teacherKey = ref.watch(teacherKeyProvider);
    final demo = ref.watch(isDemoProvider);
    final loaded = ref.watch(subjectsProvider(trackId));
    final all = loaded.value ?? const <Subject>[];
    // A teacher sees only their own subject; the admin (and the demo) all.
    final subjects = teacherKey == null ? all : all.where((s) => subjectKeyOf(s.id) == teacherKey).toList();
    final tracks = ref.watch(tracksProvider).value ?? const <Track>[];
    final subject = subjects.where((s) => s.id == subjectId).toList();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            const PageHeader(title: 'لوحة الأستاذ', subtitle: 'كل شي بتضيفه بيوصل للإدارة، وبينزل للطلاب بعد الموافقة.', trailing: StaffMenu()),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in tracks)
                  ChoiceChip(
                    label: Text(t.title),
                    selected: t.id == trackId,
                    onSelected: (_) => ref.read(studioSubjectProvider.notifier).set('${t.id}-${subjectKeyOf(subjectId)}'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (subjects.length > 1) NoorSelectField(
              label: demo ? 'المادة (تجربة: بتختار أي مادة)' : 'المادة',
              hint: 'اختار المادة',
              icon: NoorIcons.books,
              options: [for (final s in subjects) s.title],
              value: subject.isEmpty ? null : subject.first.title,
              onSelected: (t) => ref.read(studioSubjectProvider.notifier).set(subjects.firstWhere((s) => s.title == t).id),
            ),
            const SizedBox(height: 12),
            ActionCard(
              icon: NoorIcons.tutor,
              title: 'عقل المدرس',
              subtitle: 'ملفاتك وأسلوبك والتمارين المولّدة',
              highlight: true,
              onTap: () => context.push('/studio/brain'),
            ),
            const SizedBox(height: 16),
            NoorSegmented(
              items: const [
                SegmentItem('المحتوى'),
                SegmentItem('الأسئلة'),
                SegmentItem('الطلاب'),
                SegmentItem('أرقامي'),
              ],
              index: _tab,
              onChanged: (i) => setState(() => _tab = i),
            ),
            const SizedBox(height: 16),
            if (subject.isEmpty && loaded.hasValue)
              Text(
                'هالمادة مو موجودة بهالمسار. اختار مسار تاني من فوق.',
                style: TextStyle(fontSize: 14.5, color: NoorPalette.of(context).muted),
              )
            else if (subject.isEmpty)
              const AsyncStateView()
            else
              switch (_tab) {
                0 => _ContentTab(subject: subject.first),
                1 => _QuestionsTab(subject: subject.first),
                2 => _StudentsTab(subject: subject.first),
                _ => _StatsTab(subjectKey: subjectKeyOf(subjectId)),
              },
          ],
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

class _ContentTab extends ConsumerWidget {
  const _ContentTab({required this.subject});

  final Subject subject;

  Future<void> _addTitled(BuildContext context, WidgetRef ref, String title, Future<void> Function(String) add) async {
    final value = await askForText(context, title: title, hint: 'العنوان');
    if (value == null) return;
    try {
      await add(value);
      ref.invalidate(subjectProvider);
      ref.invalidate(subjectsProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ما زبط الحفظ: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    final repo = ref.watch(contentRepositoryProvider);
    final hasUnits = subject.units.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: hasUnits ? () => context.push('/studio/lesson/${subject.id}') : null,
          icon: const Icon(Icons.add_rounded),
          label: const Text(StudioScreen.newLessonLabel),
        ),
        if (!hasUnits) ...[
          const SizedBox(height: 8),
          Text(
            'ابدأ ببناء هيكل المادة: ضيف قسم، وبعدين وحداته، وبعدها بتقدر تضيف دروس.',
            style: TextStyle(fontSize: 14, height: 1.6, color: palette.muted),
          ),
        ],
        const SectionLabel('هيكل المادة'),
        for (final section in subject.sections)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Panel(
              padding: const EdgeInsets.fromLTRB(0, 4, 0, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 6, 4, 2),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(section.title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: palette.accentText)),
                        ),
                        TextButton.icon(
                          onPressed: () => _addTitled(
                            context,
                            ref,
                            'وحدة جديدة بـ«${section.title}»',
                            (t) => repo.addUnit(subject.id, section.id, t),
                          ),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text(StudioScreen.newUnitLabel),
                        ),
                      ],
                    ),
                  ),
                  if (section.units.isEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                      child: Text('ما في وحدات بعد.', style: TextStyle(fontSize: 13, color: palette.muted)),
                    ),
                  for (final unit in section.units)
                    InfoLine(
                      title: unit.title,
                      trailing: '${unit.lessons.length} دروس · ${unit.lessons.where((l) => l.isFree).length} مجاني',
                    ),
                ],
              ),
            ),
          ),
        OutlinedButton.icon(
          onPressed: () => _addTitled(context, ref, 'قسم جديد', (t) => repo.addSection(subject.id, t)),
          icon: const Icon(Icons.add_rounded),
          label: const Text(StudioScreen.newSectionLabel),
        ),
        const SectionLabel('الدروس اللي بعتّها'),
        _MySubmissions(subjectId: subject.id, kind: SubmissionKind.lesson, empty: 'لسا ما بعتت دروس من هون.'),
      ],
    );
  }
}

/// Asks for one line of text; null when cancelled or empty.
Future<String?> askForText(BuildContext context, {required String title, String? hint}) {
  final c = TextEditingController();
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
          child: const Text('ضيف'),
        ),
      ],
    ),
  );
}

class _QuestionsTab extends ConsumerWidget {
  const _QuestionsTab({required this.subject});

  final Subject subject;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    final quizzes = ref.watch(quizzesForSubjectProvider(subject.id)).value ?? const [];
    final units = quizzes.where((q) => q.unitId != null).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: () => context.push('/studio/question/${subject.id}'),
          icon: const Icon(Icons.add_rounded),
          label: const Text(StudioScreen.newQuestionLabel),
        ),
        const SectionLabel('بنك الأسئلة'),
        if (units.isEmpty)
          Text('ما في أسئلة منشورة لهالمادة لسا.', style: TextStyle(fontSize: 14, color: palette.muted))
        else
          Panel(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                for (final q in units)
                  InfoLine(title: q.title, trailing: '${q.questions.length} أسئلة'),
              ],
            ),
          ),
        const SectionLabel('الأسئلة اللي بعتّها'),
        _MySubmissions(subjectId: subject.id, kind: SubmissionKind.question, empty: 'لسا ما بعتت أسئلة.'),
      ],
    );
  }
}

class _StudentsTab extends ConsumerWidget {
  const _StudentsTab({required this.subject});

  final Subject subject;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'أسئلة ما قدر المدرس الذكي يجاوبها منيح، أو الطالب حب يسألك إنت.',
          style: TextStyle(fontSize: 14, height: 1.6, color: palette.muted),
        ),
        const SizedBox(height: 12),
        ref.watch(forwardedForSubjectProvider(subjectKeyOf(subject.id))).when(
              loading: () => const AsyncStateView(),
              error: (e, _) => AsyncStateView(error: e),
              data: (questions) => questions.isEmpty
                  ? Text('ما في أسئلة محوّلة.', style: TextStyle(fontSize: 14, color: palette.muted))
                  : Column(
                      children: [
                        for (final q in questions)
                          Padding(padding: const EdgeInsets.only(bottom: 10), child: ForwardedTile(question: q)),
                      ],
                    ),
            ),
        const SectionLabel('الإعلانات'),
        OutlinedButton.icon(
          onPressed: () => context.push('/studio/announce/${subject.id}'),
          icon: NoorIcon(NoorIcons.bell, size: 18, color: palette.accentText),
          label: const Text('إعلان لطلاب المادة'),
        ),
        const SizedBox(height: 12),
        _MySubmissions(subjectId: subject.id, kind: SubmissionKind.announcement, empty: 'ما في إعلانات.'),
      ],
    );
  }
}

/// A forwarded question with an inline reply box until it is answered.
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
            Text('جوابك: ${q.answer}', style: TextStyle(fontSize: 14.5, height: 1.6, color: palette.accentText)),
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
                child: Text(_published ? 'انضاف للأسئلة الشائعة ✓' : 'انشر بالأسئلة الشائعة'),
              ),
            ),
          ]
          else ...[
            NoorTextField(label: 'جوابك', controller: _answer, maxLines: 4),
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
                  Expanded(child: StatTile(value: '${st.subscribers}', label: 'مشترك بمادتك')),
                  const SizedBox(width: 10),
                  Expanded(child: StatTile(value: '${st.lessonViews}', label: 'مشاهدة هالشهر')),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: StatTile(value: '${st.averageQuizPercent}٪', label: 'متوسط الاختبارات')),
                  const SizedBox(width: 10),
                  Expanded(child: StatTile(value: formatSyp(st.monthIncomeSyp), label: 'حصتك هالشهر (${st.sharePercent}٪)')),
                ],
              ),
              const SectionLabel('أكتر الأسئلة للمدرس الذكي'),
              for (final q in st.topQuestions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text('• $q', style: const TextStyle(fontSize: 14.5, height: 1.5)),
                ),
              const SizedBox(height: 8),
              Text('أرقام تجريبية لحد ما نربط السيرفر.', style: TextStyle(fontSize: 12.5, color: palette.muted)),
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
