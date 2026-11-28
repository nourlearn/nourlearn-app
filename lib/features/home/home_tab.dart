import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/assessment_state.dart';
import '../../app/exams_state.dart';
import '../../app/learning.dart';
import '../../app/notices_state.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/digits.dart';
import '../../domain/content.dart';
import '../../domain/exams.dart';
import '../../widgets/motion.dart';
import '../../widgets/noor_icon.dart';

/// One colour per subject, used for its icon, bar and accents.
Color subjectColor(String subjectId) {
  final key = subjectId.substring(subjectId.indexOf('-') + 1);
  return switch (key) {
    'math' => NoorColors.blue,
    'physics' => NoorColors.violet,
    'chemistry' => NoorColors.orange,
    'biology' => NoorColors.mint,
    'arabic' => NoorColors.red,
    'english' => NoorColors.sky,
    _ => NoorColors.blue,
  };
}

/// Days in a row (ending today or yesterday) with at least one finished quiz.
int studyStreak(Map<String, List<QuizAttempt>> attempts, DateTime now) {
  final days = <DateTime>{
    for (final list in attempts.values)
      for (final a in list) DateTime(a.at.year, a.at.month, a.at.day),
  };
  var day = DateTime(now.year, now.month, now.day);
  if (!days.contains(day)) day = day.subtract(const Duration(days: 1));
  var n = 0;
  while (days.contains(day)) {
    n++;
    day = day.subtract(const Duration(days: 1));
  }
  return n;
}

/// The first tab (guide v1.6): everything moves a little — the subject word
/// rotates, progress counts up, the exam clock ticks.
class HomeTab extends ConsumerWidget {
  const HomeTab({super.key, required this.onOpenTab});

  /// Switches the bottom bar tab (1 subjects, 2 quizzes, 3 tutor…).
  final ValueChanged<int> onOpenTab;

  static String greeting(DateTime now) => now.hour < 12 ? 'صباح الخير' : 'مساء الخير';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subjects = ref.watch(subjectsProvider(ref.watch(selectedTrackProvider))).value ?? const <Subject>[];

    final header = [
      const FadeSlideIn(child: _Header()),
      const SizedBox(height: 18),
      FadeSlideIn(delay: const Duration(milliseconds: 80), child: _Rotator(subjects: subjects)),
      const SizedBox(height: 16),
      const FadeSlideIn(delay: Duration(milliseconds: 160), child: _HeroCard()),
    ];
    final subjectsBlock = [
      _SectionTitle('موادّك', action: 'عرض الكل', onAction: () => onOpenTab(1)),
      _SubjectStrip(subjects: subjects),
    ];
    final side = [
      const _SectionTitle('عالق في مسألة؟'),
      FadeSlideIn(delay: const Duration(milliseconds: 260), child: _TutorCard(onTap: () => onOpenTab(3))),
      const _ExamBlock(),
      const _SectionTitle('تحدي اليوم'),
      FadeSlideIn(delay: const Duration(milliseconds: 340), child: _ChallengeCard(onTap: () => onOpenTab(2))),
    ];

    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 900) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
            children: [...header, ...subjectsBlock, ...side],
          );
        }
        // Computer: main column and a side column.
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(32, 24, 32, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1240),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 7, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [...header, ...subjectsBlock])),
                  const SizedBox(width: 28),
                  Expanded(flex: 4, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: side)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    final firstName = ref.watch(sessionProvider).profile?.firstName ?? '';
    final streak = studyStreak(ref.watch(attemptsProvider), DateTime.now());
    final unread = ref.watch(unreadNoticesProvider);
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(gradient: NoorColors.heroGradient, borderRadius: BorderRadius.circular(16)),
          alignment: Alignment.center,
          child: Text(
            firstName.isEmpty ? '؟' : firstName.characters.first,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 19, color: Colors.white),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(HomeTab.greeting(DateTime.now()), style: TextStyle(fontSize: 13, color: palette.muted)),
              Text(firstName, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
        if (streak > 0) ...[
          _StreakChip(days: streak),
          const SizedBox(width: 8),
        ],
        Pressable(
          semanticLabel: 'بحث',
          onTap: () => context.push('/search'),
          child: _RoundIcon(icon: NoorIcons.search, scheme: scheme, palette: palette),
        ),
        const SizedBox(width: 8),
        Pressable(
          semanticLabel: 'الإشعارات',
          onTap: () => context.push('/notifications'),
          child: Badge(
            isLabelVisible: unread > 0,
            backgroundColor: NoorColors.red,
            label: Text(arabicDigits('$unread')),
            child: _RoundIcon(icon: NoorIcons.bell, scheme: scheme, palette: palette),
          ),
        ),
      ],
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon, required this.scheme, required this.palette});

  final NoorIcons icon;
  final ColorScheme scheme;
  final NoorPalette palette;

  @override
  Widget build(BuildContext context) => Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: palette.border),
        ),
        alignment: Alignment.center,
        child: NoorIcon(icon, size: 21, color: scheme.onSurface, fillOpacity: 0.15),
      );
}

/// The streak: a flame and the days; it bounces when tapped.
class _StreakChip extends StatefulWidget {
  const _StreakChip({required this.days});

  final int days;

  @override
  State<_StreakChip> createState() => _StreakChipState();
}

class _StreakChipState extends State<_StreakChip> {
  int _bumps = 0;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      semanticLabel: '${widget.days} أيام دراسة متتالية',
      onTap: () => setState(() => _bumps++),
      child: TweenAnimationBuilder<double>(
        key: ValueKey(_bumps),
        tween: Tween(begin: _bumps == 0 ? 1 : 1.25, end: 1),
        duration: const Duration(milliseconds: 500),
        curve: Curves.elasticOut,
        builder: (context, s, child) => Transform.scale(scale: s, child: child),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(color: const Color(0xFFFFF1E6), borderRadius: BorderRadius.circular(14)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const NoorIcon(NoorIcons.flame, size: 18, color: Color(0xFFC2410C), accent: NoorColors.orange, fillOpacity: 0.9),
              const SizedBox(width: 4),
              Text(
                arabicDigits('${widget.days}'),
                style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFFC2410C), fontSize: 15),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// «جاهز لـ [مادة] اليوم؟» with the subject name rotating.
class _Rotator extends StatelessWidget {
  const _Rotator({required this.subjects});

  final List<Subject> subjects;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    const big = TextStyle(fontSize: 27, fontWeight: FontWeight.w700, height: 1.35);
    final words = subjects.isEmpty ? const ['الدراسة'] : [for (final s in subjects) s.title];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('جاهز لـ', style: big),
        Row(
          children: [
            Flexible(child: RotatingWord(words: words, style: big.copyWith(color: palette.accentText))),
            const Text(' اليوم؟', style: big),
          ],
        ),
      ],
    );
  }
}

/// The big gradient card: the last lesson with its subject's progress ring,
/// or an invitation to start.
class _HeroCard extends ConsumerWidget {
  const _HeroCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final subjectId = progress.lastSubjectId;
    final LessonRef? last = subjectId == null
        ? null
        : ref.watch(subjectProvider(subjectId)).value?.refOf(progress.lastLessonId ?? '');

    final title = last == null ? 'لم تبدأ أي درس بعد' : '${last.unit.title} · الدرس ${arabicDigits('${last.index}')}';
    final tag = last == null ? 'أول خطوة' : 'تابع من حيث توقفت · ${last.subject.title}';
    final button = last == null ? 'اختر مادة' : 'أكمل الدرس';

    return Pressable(
      scale: 0.98,
      onTap: last == null ? null : () => context.push('/lesson/${last.subject.id}/${last.lesson.id}'),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: NoorColors.heroGradient,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [BoxShadow(color: NoorColors.blue.withValues(alpha: 0.35), blurRadius: 26, offset: const Offset(0, 12))],
        ),
        child: Stack(
          children: [
            PositionedDirectional(
              top: -90,
              end: -70,
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), shape: BoxShape.circle),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tag, style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.85))),
                  const SizedBox(height: 6),
                  Text(
                    last?.lesson.title ?? title,
                    style: const TextStyle(fontSize: 21, height: 1.35, fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                  if (last != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(title, style: TextStyle(fontSize: 13.5, color: Colors.white.withValues(alpha: 0.8))),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'عندما تفتح درساً، سيظهر هنا لتتابع من حيث توقفت.',
                        style: TextStyle(fontSize: 14, height: 1.6, color: Colors.white.withValues(alpha: 0.85)),
                      ),
                    ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (last != null) ...[
                        CountUpRing(value: progress.ratioFor(last.subject)),
                        const SizedBox(width: 14),
                      ],
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(15),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 14, offset: const Offset(0, 6))],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(last == null ? Icons.auto_stories_rounded : Icons.play_arrow_rounded, color: NoorColors.blue, size: 20),
                            const SizedBox(width: 6),
                            Text(button, style: const TextStyle(color: NoorColors.blue, fontWeight: FontWeight.w700, fontSize: 15)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 24, 2, 10),
      child: Row(
        children: [
          Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
          if (action != null)
            TextButton(
              onPressed: onAction,
              child: Text(action!, style: TextStyle(fontWeight: FontWeight.w600, color: palette.accentText)),
            ),
        ],
      ),
    );
  }
}

/// Subjects as cards you swipe sideways (a grid on wide screens).
class _SubjectStrip extends ConsumerWidget {
  const _SubjectStrip({required this.subjects});

  final List<Subject> subjects;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (subjects.isEmpty) return const SizedBox(height: 150);
    final progress = ref.watch(progressProvider);
    Widget card(int i) => FadeSlideIn(
          delay: Duration(milliseconds: 200 + i * 70),
          child: _SubjectCard(subject: subjects[i], ratio: progress.ratioFor(subjects[i]), index: i),
        );
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth >= 560) {
          final cols = c.maxWidth >= 760 ? 3 : 2;
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (var i = 0; i < subjects.length; i++) SizedBox(width: (c.maxWidth - 12 * (cols - 1)) / cols, child: card(i)),
            ],
          );
        }
        return SizedBox(
          height: 156,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: subjects.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) => SizedBox(width: 140, child: card(i)),
          ),
        );
      },
    );
  }
}

class _SubjectCard extends StatelessWidget {
  const _SubjectCard({required this.subject, required this.ratio, required this.index});

  final Subject subject;
  final double ratio;
  final int index;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    final color = subjectColor(subject.id);
    return Pressable(
      semanticLabel: subject.title,
      onTap: () => context.push('/subject/${subject.id}'),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: palette.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(15)),
              alignment: Alignment.center,
              child: Text(
                subject.glyph,
                textDirection: TextDirection.ltr,
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: subject.glyph.length > 2 ? 14 : 19),
              ),
            ),
            const SizedBox(height: 12),
            Text(subject.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            Text('${arabicDigits('${subject.lessonCount}')} درساً', style: TextStyle(fontSize: 12.5, color: palette.muted)),
            const SizedBox(height: 10),
            AnimatedBar(value: ratio, color: color, delay: Duration(milliseconds: 300 + index * 80)),
          ],
        ),
      ),
    );
  }
}

class _TutorCard extends StatelessWidget {
  const _TutorCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      semanticLabel: 'المدرس الذكي',
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: NoorColors.ink, borderRadius: BorderRadius.circular(24)),
        child: Row(
          children: [
            PulseRing(
              color: NoorColors.mint,
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [NoorColors.mint, NoorColors.sky]),
                  borderRadius: BorderRadius.circular(18),
                ),
                alignment: Alignment.center,
                child: const NoorIcon(NoorIcons.tutor, size: 26, color: Colors.white, fillOpacity: 0),
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('المدرس الذكي', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                  SizedBox(height: 3),
                  Row(
                    children: [
                      Flexible(child: Text('أستاذك معك، في أي ساعة ', style: TextStyle(fontSize: 13, color: Color(0xFF9AA3D6)))),
                      TypingDots(color: Color(0xFF9AA3D6), size: 5),
                    ],
                  ),
                ],
              ),
            ),
            const NoorIcon(NoorIcons.forward, size: 20, color: Colors.white, fillOpacity: 0),
          ],
        ),
      ),
    );
  }
}

/// The next comprehensive exam with a live clock (only when one is set).
class _ExamBlock extends ConsumerWidget {
  const _ExamBlock();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exam = ref.watch(nextExamProvider);
    if (exam == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    final open = DateTime.now().isAfter(exam.startsAt);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionTitle(exam.title),
        Pressable(
          scale: 0.98,
          onTap: () => context.push('/big-exam'),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.surfaceContainer,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: palette.border),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 10,
              spacing: 10,
              children: [
                Text(open ? 'الامتحان جارٍ الآن' : 'يبدأ بعد', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                if (!open) LiveCountdown(target: exam.startsAt),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      semanticLabel: 'تحدي اليوم',
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [NoorColors.orange, NoorColors.red]),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: NoorColors.red.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 10))],
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(18)),
              alignment: Alignment.center,
              child: const NoorIcon(NoorIcons.target, size: 26, color: Colors.white, fillOpacity: 0),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('جرّب اختباراً سريعاً', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                  SizedBox(height: 3),
                  Text('كل يوم اختبار، وسلسلة أيامك تكبر', style: TextStyle(fontSize: 13, color: Colors.white)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
