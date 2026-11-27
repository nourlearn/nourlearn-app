import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/assessment_state.dart';
import '../../app/exams_state.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/arabic_text.dart';
import '../../domain/big_exam.dart';
import '../../domain/exams.dart';
import '../../widgets/noor_icon.dart';
import '../../widgets/progress.dart';
import '../../widgets/segmented.dart';
import '../billing/billing_widgets.dart';
import 'quiz_screen.dart';

String _two(int n) => n.toString().padLeft(2, '0');

/// Countdown to the comprehensive exam, then the exam, then the result.
class BigExamScreen extends ConsumerStatefulWidget {
  const BigExamScreen({super.key});

  static const startLabel = 'ابدأ الامتحان';
  static const demoStartLabel = 'تجربة: خلّيه يبلّش هلق';

  @override
  ConsumerState<BigExamScreen> createState() => _BigExamScreenState();
}

class _BigExamScreenState extends ConsumerState<BigExamScreen> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    final now = DateTime.now();
    final exam = ref.watch(nextExamProvider);
    final attempts = ref.watch(attemptsProvider);
    final repo = ref.watch(assessmentRepositoryProvider);
    final done = exam == null ? null : attempts.bestFor(exam.id);

    Widget countdownCell(int value, String label) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.border),
            ),
            child: Column(
              children: [
                Text(_two(value), style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: palette.accentText)),
                Text(label, style: TextStyle(fontSize: 12.5, color: palette.muted)),
              ],
            ),
          ),
        );

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            const PageHeader(
              title: 'الامتحان الشامل',
              subtitle: 'بيوم وساعة محددين لكل الطلاب، بنفس الأسئلة بترتيب مختلف. المدرس الذكي بيتسكّر وقت الامتحان.',
            ),
            const SizedBox(height: 18),
            if (ref.watch(scheduledExamsProvider).isLoading)
              const AsyncStateView()
            else if (exam == null)
              Panel(
                child: Text(
                  'ما في امتحان شامل محدد لمسارك هلق. بيوصلك إشعار لما الإدارة تحدد الموعد.',
                  style: TextStyle(fontSize: 15, height: 1.7, color: palette.muted),
                ),
              )
            else ...[
              Panel(
                highlight: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(exam.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                      '${shortDate(exam.startsAt)} · الساعة ${_two(exam.startsAt.hour)}:${_two(exam.startsAt.minute)} · ${exam.minutes} دقيقة',
                      style: TextStyle(fontSize: 14, color: palette.muted),
                    ),
                    const SizedBox(height: 16),
                    if (exam.phase(now) == ExamPhase.upcoming) ...[
                      Builder(
                        builder: (context) {
                          final left = exam.startsAt.difference(now);
                          return Row(
                            children: [
                              countdownCell(left.inDays, 'يوم'),
                              const SizedBox(width: 8),
                              countdownCell(left.inHours % 24, 'ساعة'),
                              const SizedBox(width: 8),
                              countdownCell(left.inMinutes % 60, 'دقيقة'),
                              const SizedBox(width: 8),
                              countdownCell(left.inSeconds % 60, 'ثانية'),
                            ],
                          );
                        },
                      ),
                      if (repo.isDemo) ...[
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: () async {
                            await repo.schedule(exam.copyWith(startsAt: DateTime.now().subtract(const Duration(seconds: 1))));
                            ref.invalidate(scheduledExamsProvider);
                          },
                          child: const Text(BigExamScreen.demoStartLabel),
                        ),
                      ],
                    ] else if (done != null) ...[
                      Text('خلّصت الامتحان: ${done.percent}٪', style: TextStyle(fontSize: 16, color: palette.accentText)),
                      const SizedBox(height: 10),
                      FilledButton(
                        onPressed: () => context.push('/big-exam/run/${exam.id}'),
                        child: const Text('شوف النتيجة والتخصصات'),
                      ),
                    ] else ...[
                      Text(
                        'الامتحان بلّش! باقي ${exam.endsAt.difference(now).inMinutes + 1} دقيقة ليتسكّر.',
                        style: TextStyle(fontSize: 15, color: palette.accentText),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () => context.push('/big-exam/run/${exam.id}'),
                        child: const Text(BigExamScreen.startLabel),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'بعد الامتحان بتشوف معدّلك المتوقع، والتخصصات اللي بتوصلها، ونقاط ضعفك مع زر «راجعها مع المدرس».',
                style: TextStyle(fontSize: 14, height: 1.7, color: palette.muted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The exam itself; once submitted (or already taken) shows [BigExamResult].
class BigExamRunScreen extends ConsumerWidget {
  const BigExamRunScreen({super.key, required this.examId});

  final String examId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final taken = ref.watch(attemptsProvider).bestFor(examId);
    return Scaffold(
      body: SafeArea(
        child: ref.watch(bigExamPaperProvider(examId)).when(
              loading: () => const AsyncStateView(),
              error: (e, _) => AsyncStateView(error: e),
              data: (paper) {
                if (paper == null) return const AsyncStateView(error: 'not found');
                if (taken != null) return BigExamResult(paper: paper, attempt: taken);
                final now = DateTime.now();
                if (paper.exam.phase(now) != ExamPhase.open) {
                  return Center(child: Text(paper.exam.phase(now) == ExamPhase.upcoming ? 'الامتحان لسا ما بلّش' : 'انتهى وقت الامتحان'));
                }
                final q = paper.quiz;
                final minutesLeft = paper.exam.endsAt.difference(now).inMinutes + 1;
                return QuizRunner(
                  quiz: Quiz(
                    id: q.id,
                    subjectId: q.subjectId,
                    title: q.title,
                    kind: q.kind,
                    minutes: minutesLeft < q.minutes ? minutesLeft : q.minutes,
                    questions: q.questions,
                  ),
                  closeWarning: 'إذا طلعت، بينسلّم الامتحان هيك وما فيك ترجع تفوت. متأكد؟',
                  resultBuilder: (attempt) => BigExamResult(paper: paper, attempt: attempt),
                );
              },
            ),
      ),
    );
  }
}

class BigExamResult extends ConsumerWidget {
  const BigExamResult({super.key, required this.paper, required this.attempt});

  final BigExamPaper paper;
  final QuizAttempt attempt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    final percent = attempt.ratio * 100;
    final target = ref.watch(sessionProvider).profile?.targetSpecialization;
    final table = ref.watch(cutoffsProvider).value ?? const CutoffTable(maxTotal: CutoffTable.defaultMaxTotal, items: []);
    final cutoffs = table.items;
    final total = table.totalOf(percent);
    final targetCutoff = cutoffs.where((c) => c.specialization == target).toList();
    final weak = weakPoints(attempt, paper.unitOf, paper.quiz.questions);
    final reachColors = {
      Reach.reachable: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF6BCB8B) : const Color(0xFF2E7D4F),
      Reach.close: palette.accentText,
      Reach.far: Theme.of(context).colorScheme.error,
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        const PageHeader(title: 'نتيجة الامتحان الشامل'),
        const SizedBox(height: 16),
        Center(child: ProgressRing(value: attempt.ratio, size: 120)),
        const SizedBox(height: 12),
        Text(
          'مجموعك المتوقع: ${totalLabel(total)} من ${totalLabel(table.maxTotal)}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        Text(
          '${attempt.correctCount} صح من ${attempt.total}',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14.5, color: palette.muted),
        ),
        if (targetCutoff.isNotEmpty) ...[
          const SizedBox(height: 16),
          Panel(
            highlight: true,
            child: Text(
              total >= targetCutoff.first.total
                  ? 'هدفك $target: مجموعك بيوصلها 👏'
                  : 'هدفك $target بدها ${totalLabel(targetCutoff.first.total)}، يعني ناقصك '
                      '${totalLabel(targetCutoff.first.total - total)} علامة.',
              style: const TextStyle(fontSize: 15.5, height: 1.6),
            ),
          ),
        ],
        const SectionLabel('التخصصات'),
        for (final c in cutoffs)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    c.specialization,
                    style: TextStyle(fontSize: 15, fontWeight: c.specialization == target ? FontWeight.w700 : FontWeight.w500),
                  ),
                ),
                Text(totalLabel(c.total), style: TextStyle(fontSize: 13.5, color: palette.muted)),
                const SizedBox(width: 10),
                Tag(table.reach(total, c.total).label, color: reachColors[table.reach(total, c.total)]),
              ],
            ),
          ),
        Text(
          'حسب مجاميع القبول للسنة الماضية. تقدير، مو ضمان.',
          style: TextStyle(fontSize: 12.5, color: palette.muted),
        ),
        const SectionLabel('نقاط الضعف'),
        if (weak.isEmpty)
          Text('ولا غلطة! 🎯', style: TextStyle(fontSize: 15, color: palette.accentText))
        else
          for (final w in weak)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Panel(
                padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(w.unitTitle, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                          Text('غلطت بـ ${w.wrong} من ${w.total}', style: TextStyle(fontSize: 13, color: palette.muted)),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        final subjectId = subjectIdOfLesson(w.unitId);
                        context.push('/tutor?subject=$subjectId&lesson=${Uri.encodeQueryComponent(w.unitTitle)}');
                      },
                      icon: NoorIcon(NoorIcons.tutor, size: 18, color: palette.accentText),
                      label: Text('راجعها مع المدرس', style: TextStyle(color: palette.accentText)),
                    ),
                  ],
                ),
              ),
            ),
        const SizedBox(height: 10),
        Text(
          'العرض بالنسبة المئوية لحد ما نعتمد طريقة الوزارة لحساب المجموع.',
          style: TextStyle(fontSize: 12.5, color: palette.muted),
        ),
      ],
    );
  }
}
