import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/exams_state.dart';
import '../../app/theme.dart';
import '../../domain/exams.dart';
import '../../core/digits.dart';
import '../../widgets/motion.dart';
import '../../widgets/noor_icon.dart';
import '../../widgets/math_text.dart';
import '../../widgets/progress.dart';
import '../../widgets/question_image.dart';
import '../../widgets/segmented.dart';

const _letters = ['أ', 'ب', 'ج', 'د', 'هـ', 'و'];

String _clock(int seconds) => '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

Color _rightColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? const Color(0xFF6BCB8B) : const Color(0xFF2E7D4F);

/// Takes a quiz with a countdown, then shows the result and a full review.
class QuizScreen extends ConsumerWidget {
  const QuizScreen({super.key, required this.quizId});

  final String quizId;

  static const nextLabel = 'التالي';
  static const submitLabel = 'تسليم';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: SafeArea(
        child: ref.watch(quizProvider(quizId)).when(
              loading: () => const AsyncStateView(),
              error: (e, _) => AsyncStateView(error: e),
              data: (quiz) => quiz == null ? const AsyncStateView(error: 'not found') : QuizRunner(quiz: quiz),
            ),
      ),
    );
  }
}

/// Runs one quiz: countdown, questions, submit. Shows [resultBuilder] after
/// submitting, or the standard result with a review and retry.
class QuizRunner extends ConsumerStatefulWidget {
  const QuizRunner({super.key, required this.quiz, this.resultBuilder, this.closeWarning});

  final Quiz quiz;
  final Widget Function(QuizAttempt attempt)? resultBuilder;

  /// Asked before leaving mid-quiz (the comprehensive exam can't be retaken).
  final String? closeWarning;

  @override
  ConsumerState<QuizRunner> createState() => _QuizRunnerState();
}

class _QuizRunnerState extends ConsumerState<QuizRunner> {
  final Map<String, int> _answers = {};
  int _index = 0;
  late int _left = widget.quiz.minutes * 60;
  Timer? _timer;
  QuizAttempt? _result;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    _answers.clear();
    _index = 0;
    _left = widget.quiz.minutes * 60;
    _result = null;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _left--);
      if (_left <= 0) _finish();
    });
  }

  void _finish() {
    _timer?.cancel();
    final attempt = grade(widget.quiz, _answers, seconds: widget.quiz.minutes * 60 - _left);
    ref.read(attemptsProvider.notifier).add(attempt);
    setState(() => _result = attempt);
    // A good mark gets a celebration.
    if (attempt.percent >= 70) {
      showConfetti(context);
      showFloatingText(context, '+${arabicDigits('${attempt.correctCount * 10}')}');
    }
  }

  Future<void> _submit() async {
    final missing = widget.quiz.questions.length - _answers.length;
    if (missing > 0) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('في أسئلة ما جاوبتها'),
          content: Text('باقي $missing من ${widget.quiz.questions.length}. بدك تسلّم هيك؟'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('رجوع')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text(QuizScreen.submitLabel)),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    _finish();
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    if (result != null && widget.resultBuilder != null) return widget.resultBuilder!(result);
    if (result != null) {
      return _ResultView(quiz: widget.quiz, attempt: result, onRetry: () => setState(_start));
    }
    final quiz = widget.quiz;
    final question = quiz.questions[_index];
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    final last = _index == quiz.questions.length - 1;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            children: [
              Row(
                children: [
                  IconButton.outlined(
                    tooltip: 'إغلاق',
                    onPressed: () async {
                      final warning = widget.closeWarning;
                      if (warning != null) {
                        final leave = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            content: Text(warning),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('كمّل')),
                              FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('اطلع')),
                            ],
                          ),
                        );
                        if (leave != true) return;
                        _finish();
                        return;
                      }
                      if (context.mounted) Navigator.of(context).maybePop();
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(quiz.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainer,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _left < 60 ? scheme.error : palette.border),
                    ),
                    child: Text(
                      _clock(_left),
                      textDirection: TextDirection.ltr,
                      style: TextStyle(fontWeight: FontWeight.w700, color: _left < 60 ? scheme.error : null),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'السؤال ${_index + 1} من ${quiz.questions.length}',
                style: TextStyle(fontSize: 13.5, color: palette.muted),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var i = 0; i < quiz.questions.length; i++)
                    Expanded(
                      child: Container(
                        height: 4,
                        margin: const EdgeInsets.symmetric(horizontal: 1.5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(2),
                          color: i == _index
                              ? scheme.primary
                              : _answers.containsKey(quiz.questions[i].id)
                                  ? scheme.primary.withValues(alpha: 0.45)
                                  : palette.border,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 22),
              if (question.imageId != null) ...[QuestionImage(question.imageId!), const SizedBox(height: 14)],
              MathText(question.text, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, height: 1.6)),
              const SizedBox(height: 18),
              for (var i = 0; i < question.options.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _OptionTile(
                    letter: _letters[i],
                    text: question.options[i],
                    selected: _answers[question.id] == i,
                    onTap: () => setState(() => _answers[question.id] = i),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
          child: Row(
            children: [
              SizedBox(
                width: 110,
                child: OutlinedButton(
                  onPressed: _index == 0 ? null : () => setState(() => _index--),
                  child: const Text('السابق'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: last ? _submit : () => setState(() => _index++),
                  child: Text(last ? QuizScreen.submitLabel : QuizScreen.nextLabel),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({required this.letter, required this.text, required this.selected, required this.onTap});

  final String letter;
  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    return Semantics(
      selected: selected,
      button: true,
      child: Pressable(
        scale: 0.97,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: selected ? scheme.surfaceContainerHigh : scheme.surfaceContainer,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: selected ? scheme.primary : palette.border, width: selected ? 2 : 1.2),
            boxShadow: selected ? [BoxShadow(color: scheme.primary.withValues(alpha: 0.18), blurRadius: 14, offset: const Offset(0, 6))] : null,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: selected ? scheme.primary : null,
                    border: selected ? null : Border.all(color: palette.border),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    letter,
                    style: TextStyle(fontWeight: FontWeight.w700, color: selected ? scheme.onPrimary : palette.muted),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: MathText(
                    text,
                    style: TextStyle(fontSize: 17, fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultView extends StatelessWidget {
  const _ResultView({required this.quiz, required this.attempt, required this.onRetry});

  final Quiz quiz;
  final QuizAttempt attempt;
  final VoidCallback onRetry;

  static const retryLabel = 'إعادة الاختبار';

  String get _verdict {
    final p = attempt.percent;
    if (p >= 90) return 'ممتاز!';
    if (p >= 70) return 'منيح كتير';
    if (p >= 50) return 'منيح، بدك شوية مراجعة';
    return 'لازم ترجع تراجع الوحدة';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    final right = _rightColor(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        Center(child: ProgressRing(value: attempt.ratio, size: 120)),
        const SizedBox(height: 16),
        Text(_verdict, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(
          '${attempt.correctCount} صح من ${attempt.total} · الوقت ${_clock(attempt.seconds)}',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: palette.muted),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(onPressed: () => Navigator.of(context).maybePop(), child: const Text('رجوع')),
            ),
            const SizedBox(width: 10),
            Expanded(child: FilledButton(onPressed: onRetry, child: const Text(retryLabel))),
          ],
        ),
        const SizedBox(height: 26),
        const Text('مراجعة الأجوبة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        for (var i = 0; i < quiz.questions.length; i++)
          Builder(
            builder: (context) {
              final q = quiz.questions[i];
              final chosen = attempt.answers[q.id];
              final ok = chosen == q.correct;
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: ok ? right.withValues(alpha: 0.6) : scheme.error.withValues(alpha: 0.6)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        NoorIcon(
                          ok ? NoorIcons.check : NoorIcons.alert,
                          size: 20,
                          color: ok ? right : scheme.error,
                          accent: ok ? right : scheme.error,
                          fillOpacity: 0.2,
                        ),
                        const SizedBox(width: 8),
                        Text('السؤال ${i + 1}', style: TextStyle(fontWeight: FontWeight.w700, color: ok ? right : scheme.error)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (q.imageId != null) ...[QuestionImage(q.imageId!, maxHeight: 180), const SizedBox(height: 8)],
                    MathText(q.text, style: const TextStyle(fontSize: 16, height: 1.6, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    if (!ok)
                      Text(
                        chosen == null ? 'ما جاوبت' : 'جوابك: ${q.options[chosen]}',
                        style: TextStyle(fontSize: 14.5, color: scheme.error),
                      ),
                    Text('الجواب الصح: ${q.options[q.correct]}', style: TextStyle(fontSize: 14.5, color: right)),
                    if (q.explanation != null) ...[
                      const SizedBox(height: 8),
                      Text(q.explanation!, style: TextStyle(fontSize: 14, height: 1.7, color: palette.muted)),
                    ],
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}
