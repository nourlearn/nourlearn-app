import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/exams_state.dart';
import '../../app/assessment_state.dart';
import '../../app/billing_state.dart';
import '../../app/learning.dart';
import '../../app/theme.dart';
import '../../domain/content.dart';
import '../../domain/big_exam.dart';
import '../../domain/exams.dart';
import '../../widgets/action_card.dart';
import '../../widgets/noor_icon.dart';
import '../../widgets/segmented.dart';
import '../billing/billing_widgets.dart';
import '../subjects/locked_sheet.dart';

/// The quizzes of one subject, as cards.
class QuizList extends ConsumerWidget {
  const QuizList({super.key, required this.subjectId});

  final String subjectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    return ref.watch(quizzesForSubjectProvider(subjectId)).when(
          loading: () => const AsyncStateView(),
          error: (e, _) => AsyncStateView(error: e),
          data: (quizzes) => quizzes.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'لم يُضف أستاذ المادة أسئلة بعد. تُنشر الاختبارات قريباً.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, height: 1.7, color: palette.muted),
                  ),
                )
              : Column(
                  children: [
                    for (final q in quizzes)
                      Padding(padding: const EdgeInsets.only(bottom: 10), child: QuizCard(quiz: q)),
                  ],
                ),
        );
  }
}

class QuizCard extends ConsumerWidget {
  const QuizCard({super.key, required this.quiz});

  final Quiz quiz;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    final subscribed = ref.watch(subjectAccessProvider(quiz.subjectId));
    final best = ref.watch(attemptsProvider).bestFor(quiz.id);
    final locked = !canOpenQuiz(quiz, subscribed: subscribed);
    final isModel = quiz.kind == QuizKind.examModel;

    return Material(
      color: scheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isModel ? scheme.primary.withValues(alpha: 0.5) : palette.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => locked ? showLockedSheet(context, ref, subjectId: quiz.subjectId) : context.push('/quiz/${quiz.id}'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: isModel ? scheme.primary : scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: NoorIcon(
                  locked ? NoorIcons.lock : NoorIcons.exam,
                  size: 23,
                  color: isModel ? scheme.onPrimary : (locked ? palette.muted : scheme.onSurface),
                  fillOpacity: isModel ? 0 : 0.45,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(quiz.title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text(
                      '${quiz.questions.length} أسئلة · ${quiz.minutes} دقيقة${quiz.isFree ? ' · مجاني' : ''}',
                      style: TextStyle(fontSize: 12.5, color: palette.muted),
                    ),
                  ],
                ),
              ),
              if (best != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'أفضل: ${best.percent}٪',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: palette.accentText),
                  ),
                )
              else
                NoorIcon(NoorIcons.forward, size: 18, color: palette.muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom-bar tab: quizzes of every subject in the chosen track.
class ExamsTab extends ConsumerWidget {
  const ExamsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    final trackId = ref.watch(selectedTrackProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        const Text('الاختبارات', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(
          'اختبار لكل وحدة، ونماذج امتحانية على شكل امتحان البكالوريا.',
          style: TextStyle(fontSize: 14, color: palette.muted),
        ),
        const SizedBox(height: 18),
        Builder(
          builder: (context) {
            final exam = ref.watch(nextExamProvider);
            return ActionCard(
              icon: NoorIcons.calendar,
              title: 'الامتحان الشامل',
              subtitle: exam == null
                  ? 'لا يوجد موعد محدد الآن'
                  : exam.phase(DateTime.now()) == ExamPhase.open
                      ? 'بدأ الآن! ادخل قبل انتهاء الوقت'
                      : 'يوم ${shortDate(exam.startsAt)} الساعة ${exam.startsAt.hour}:${exam.startsAt.minute.toString().padLeft(2, '0')}',
              highlight: exam != null,
              onTap: () => context.push('/big-exam'),
            );
          },
        ),
        const SizedBox(height: 18),
        ref.watch(subjectsProvider(trackId)).when(
              loading: () => const AsyncStateView(),
              error: (e, _) => AsyncStateView(error: e),
              data: (subjects) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [for (final s in subjects) _SubjectQuizzes(subject: s)],
              ),
            ),
      ],
    );
  }
}

class _SubjectQuizzes extends ConsumerWidget {
  const _SubjectQuizzes({required this.subject});

  final Subject subject;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    final quizzes = ref.watch(quizzesForSubjectProvider(subject.id));
    final count = quizzes.when(data: (q) => q.length, loading: () => 0, error: (e, st) => 0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(subject.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              ),
              Text(count == 0 ? 'قريباً' : '$count اختبار', style: TextStyle(fontSize: 13, color: palette.muted)),
            ],
          ),
          const SizedBox(height: 10),
          if (count > 0) QuizList(subjectId: subject.id),
        ],
      ),
    );
  }
}
