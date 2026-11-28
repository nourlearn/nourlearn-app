import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/assessment_state.dart';
import '../../app/learning.dart';
import '../../app/shell_state.dart';
import '../../app/theme.dart';
import '../../app/tutor_state.dart';
import '../../domain/content.dart';
import '../../domain/studio.dart';
import '../../domain/tutor.dart';
import '../home/home_tab.dart' show subjectColor;
import '../../widgets/brand_mark.dart';
import '../../widgets/form_page.dart';
import '../../widgets/math_keys.dart';
import '../../widgets/math_text.dart';
import '../../widgets/motion.dart';
import '../../widgets/noor_icon.dart';

/// The smart tutor chat: pick a subject, ask, and forward to the teacher.
/// Used as the bottom-bar tab and, with a lesson, as its own page.
class TutorView extends ConsumerStatefulWidget {
  const TutorView({super.key, this.initialSubjectId, this.lessonTitle, this.showBack = false});

  final String? initialSubjectId;
  final String? lessonTitle;
  final bool showBack;

  static const forwardLabel = 'تحويل إلى الأستاذ';
  static const sendTooltip = 'إرسال';
  static const lockedText = 'المدرس الذكي مغلق حتى ينتهي الامتحان الشامل.';

  @override
  ConsumerState<TutorView> createState() => _TutorViewState();
}

class _TutorViewState extends ConsumerState<TutorView> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  bool _mathOpen = false;

  /// Swaps the phone keyboard for the math keyboard and back.
  void _toggleMath() {
    final open = !_mathOpen;
    setState(() => _mathOpen = open);
    ref.read(mathKeyboardOpenProvider.notifier).set(open);
    if (open) {
      _focus.unfocus();
    } else {
      _focus.requestFocus();
    }
  }

  void _closeMath() {
    if (!_mathOpen) return;
    setState(() => _mathOpen = false);
    ref.read(mathKeyboardOpenProvider.notifier).set(false);
  }
  final _scroll = ScrollController();
  String? _subjectId;
  bool _waiting = false;

  @override
  void initState() {
    super.initState();
    _subjectId = widget.initialSubjectId;
    // Redraw the composer's outline when it gains or loses focus.
    _focus.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _send(String subjectId, [String? preset]) async {
    final text = (preset ?? _input.text).trim();
    if (text.isEmpty || _waiting) return;
    setState(() => _waiting = true);
    _input.clear();
    _toBottom();
    try {
      await ref.read(tutorProvider.notifier).ask(subjectId, text, lessonTitle: widget.lessonTitle);
    } on TutorLimitReached {
      if (mounted) {
        _input.text = text;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('انتهت أسئلة اليوم. تعود غداً، أو اشترك في الباقة المميّزة لأسئلة أكثر.'),
            action: SnackBarAction(label: 'الباقات', onPressed: () => context.push('/plans')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _waiting = false);
      _toBottom();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    final trackId = widget.initialSubjectId == null
        ? ref.watch(selectedTrackProvider)
        : widget.initialSubjectId!.substring(0, widget.initialSubjectId!.indexOf('-'));
    final subjects = ref.watch(subjectsProvider(trackId)).value ?? const <Subject>[];
    final subjectId = _subjectId ??
        (subjects.isEmpty ? null : subjects.firstWhere((s) => s.id.endsWith('-math'), orElse: () => subjects.first).id);
    final subject = subjects.where((s) => s.id == subjectId).firstOrNull;
    final tutor = ref.watch(tutorProvider);
    final limit = ref.watch(tutorDailyLimitProvider);
    final left = (limit - ref.read(tutorProvider.notifier).usedToday(DateTime.now())).clamp(0, limit).toInt();
    final thread = subjectId == null ? const <TutorMessage>[] : tutor.thread(subjectId);
    final locked = examRunning(ref);
    final canWrite = subjectId != null && !locked;
    final mathSubject = subjectId != null && hasMathKeys(subjectKeyOf(subjectId));

    return Column(
      children: [
        // ── Top bar: back, the subject picker in the middle, questions left.
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: palette.border.withValues(alpha: 0.6)))),
          child: Row(
            children: [
              if (widget.showBack) const NoorBackButton() else const NoorLogo(size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _SubjectPicker(
                      subjects: subjects,
                      current: subject,
                      onPick: (id) => setState(() => _subjectId = id),
                    ),
                    Text(
                      widget.lessonTitle == null ? 'متبقٍّ $left من $limit أسئلة اليوم' : '${widget.lessonTitle} · متبقٍّ $left',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: palette.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // ── Conversation.
        Expanded(
          child: thread.isEmpty
              ? _EmptyThread(
                  subjectTitle: subject?.title,
                  subjectIsMath: subjectId?.endsWith('-math') ?? false,
                  onPick: canWrite ? (q) => _send(subjectId, q) : null,
                )
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  itemCount: thread.length + (_waiting ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (i == thread.length) return const FadeSlideIn(child: _TutorTurn(child: TypingDots()));
                    final m = thread[i];
                    if (m.note) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(color: scheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(999)),
                            child: Text(m.text, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: palette.accentText)),
                          ),
                        ),
                      );
                    }
                    if (m.fromStudent) {
                      final canForward = !m.forwarded && i + 1 < thread.length;
                      return FadeSlideIn(
                        key: ValueKey('in-${m.id}'),
                        child: _StudentTurn(
                          text: m.text,
                          forward: canForward ? () => ref.read(tutorProvider.notifier).forward(subjectId!, m) : null,
                        ),
                      );
                    }
                    final fresh = i == thread.length - 1 && DateTime.now().difference(m.at).inSeconds < 20;
                    return FadeSlideIn(
                      key: ValueKey('in-${m.id}'),
                      child: _TutorTurn(
                        text: m.text,
                        child: fresh ? _StreamingMath(m.text, key: ValueKey(m.id)) : MathText(m.text, style: _answerStyle),
                      ),
                    );
                  },
                ),
        ),
        if (locked)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            color: scheme.errorContainer,
            child: Text(
              TutorView.lockedText,
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onErrorContainer, fontWeight: FontWeight.w700),
            ),
          ),
        // ── Composer: one rounded box, like the chat apps students know.
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _input,
            builder: (context, value, _) {
              final text = value.text;
              final empty = text.trim().isEmpty;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // The question as the tutor will read it, drawn like a book.
                  AnimatedSize(
                    duration: const Duration(milliseconds: 200),
                    child: MathText.hasMath(text)
                        ? Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('هكذا سيُكتب سؤالك:', style: TextStyle(fontSize: 12, color: palette.muted)),
                                const SizedBox(height: 4),
                                MathText(text, style: const TextStyle(fontSize: 18, height: 1.6)),
                              ],
                            ),
                          )
                        : const SizedBox(width: double.infinity),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainer,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: _focus.hasFocus || _mathOpen ? scheme.primary.withValues(alpha: 0.6) : palette.border),
                      boxShadow: [BoxShadow(color: NoorColors.ink.withValues(alpha: 0.06), blurRadius: 18, offset: const Offset(0, 6))],
                    ),
                    padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
                    child: Column(
                      children: [
                        TextField(
                          controller: _input,
                          focusNode: _focus,
                          enabled: canWrite,
                          onTap: _closeMath,
                          minLines: 1,
                          maxLines: 5,
                          style: const TextStyle(fontSize: 16.5, height: 1.5),
                          textInputAction: TextInputAction.newline,
                          decoration: InputDecoration(
                            hintText: subject == null ? 'اسأل المدرس الذكي…' : 'اسأل عن ${subject.title}…',
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                          ),
                        ),
                        Row(
                          children: [
                            if (mathSubject) ...[
                              MathKeyboardButton(open: _mathOpen, onPressed: canWrite ? _toggleMath : () {}),
                              const SizedBox(width: 4),
                            ],
                            IconButton(
                              tooltip: 'تصوير المسألة (قريباً)',
                              onPressed: null,
                              icon: NoorIcon(NoorIcons.camera, size: 22, color: palette.muted.withValues(alpha: 0.5)),
                            ),
                            const Spacer(),
                            // Dim while empty; sending nothing does nothing.
                            AnimatedOpacity(
                              duration: const Duration(milliseconds: 200),
                              opacity: empty ? 0.45 : 1,
                              child: IconButton.filled(
                                tooltip: TutorView.sendTooltip,
                                style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
                                onPressed: !canWrite || _waiting ? null : () => _send(subjectId),
                                icon: const Icon(Icons.arrow_upward_rounded),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        // The math keyboard sits where the phone keyboard would.
        AnimatedSize(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          child: _mathOpen && subjectId != null
              ? SafeArea(top: false, child: MathKeyboard(controller: _input, subjectKey: subjectKeyOf(subjectId)))
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

const _answerStyle = TextStyle(fontSize: 16, height: 1.8);

/// The subject name with a small arrow; tap to switch subject.
class _SubjectPicker extends StatelessWidget {
  const _SubjectPicker({required this.subjects, required this.current, required this.onPick});

  final List<Subject> subjects;
  final Subject? current;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    return PopupMenuButton<String>(
      tooltip: 'تغيير المادة',
      onSelected: onPick,
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      itemBuilder: (context) => [
        for (final s in subjects)
          PopupMenuItem(
            value: s.id,
            child: Row(
              children: [
                Container(width: 10, height: 10, decoration: BoxDecoration(color: subjectColor(s.id), shape: BoxShape.circle)),
                const SizedBox(width: 10),
                Text(s.title, style: TextStyle(fontWeight: s.id == current?.id ? FontWeight.w700 : FontWeight.w400)),
              ],
            ),
          ),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('المدرس الذكي · ', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: palette.muted)),
          Flexible(
            child: Text(
              current?.title ?? '',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: palette.accentText),
            ),
          ),
          Icon(Icons.keyboard_arrow_down_rounded, color: palette.accentText),
        ],
      ),
    );
  }
}

/// The student's message: a soft bubble on the start side.
class _StudentTurn extends StatelessWidget {
  const _StudentTurn({required this.text, this.forward});

  final String text;
  final VoidCallback? forward;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                decoration: BoxDecoration(color: scheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(22)),
                child: MathText(text, style: const TextStyle(fontSize: 16, height: 1.6)),
              ),
            ),
          ),
          if (forward != null)
            TextButton.icon(
              onPressed: forward,
              icon: NoorIcon(NoorIcons.forward, size: 16, color: palette.accentText, fillOpacity: 0),
              label: Text(TutorView.forwardLabel, style: TextStyle(color: palette.accentText, fontSize: 13.5)),
            ),
        ],
      ),
    );
  }
}

/// The tutor's answer: no bubble, full width, with the logo and actions.
class _TutorTurn extends StatelessWidget {
  const _TutorTurn({required this.child, this.text});

  final Widget child;
  final String? text;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(padding: EdgeInsets.only(top: 2), child: NoorLogo(size: 30)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                child,
                if (text != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'نسخ',
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: text!));
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('نُسخت الإجابة')));
                        },
                        icon: Icon(Icons.copy_rounded, size: 18, color: palette.muted),
                      ),
                      IconButton(
                        tooltip: 'الاستماع بصوت الأستاذ (قريباً)',
                        visualDensity: VisualDensity.compact,
                        onPressed: null,
                        icon: Icon(Icons.volume_up_rounded, size: 20, color: palette.muted.withValues(alpha: 0.5)),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The newest answer writes itself out word by word, maths drawn as it comes.
class _StreamingMath extends StatefulWidget {
  const _StreamingMath(this.text, {super.key});

  final String text;

  @override
  State<_StreamingMath> createState() => _StreamingMathState();
}

class _StreamingMathState extends State<_StreamingMath> {
  late final _cuts = [for (final m in RegExp(r'\s').allMatches(widget.text)) m.end, widget.text.length];
  int _n = 0;
  Timer? _t;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_t != null) return;
    if (reduceMotion(context)) {
      _n = _cuts.length;
      return;
    }
    _t = Timer.periodic(const Duration(milliseconds: 45), (t) {
      if (!mounted) return t.cancel();
      setState(() => _n++);
      if (_n >= _cuts.length) t.cancel();
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shown = _n >= _cuts.length ? widget.text : widget.text.substring(0, _cuts[_n.clamp(0, _cuts.length - 1)]);
    return MathText(shown, style: _answerStyle);
  }
}

class _EmptyThread extends StatelessWidget {
  const _EmptyThread({required this.subjectTitle, required this.subjectIsMath, required this.onPick});

  final String? subjectTitle;
  final bool subjectIsMath;
  final ValueChanged<String>? onPick;

  static const _mathIdeas = [
    ('اشرح لي النهايات', 'lim(x→2) (x^(2)−4)/(x−2)'),
    ('كيف أشتق تابعاً أسّياً؟', 'f(x) = e^(2x)'),
    ('طويلة العدد العقدي', '|z| = √(a^2+b^2)'),
    ('اللوغاريتم', 'ln(a·b) = ln a + ln b'),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: c.maxHeight - 48),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const PulseRing(color: NoorColors.blue, radius: 22, child: NoorLogo(size: 64)),
              const SizedBox(height: 18),
              Text(
                subjectTitle == null ? 'ماذا تريد أن تفهم اليوم؟' : 'ماذا تريد أن تفهم في $subjectTitle اليوم؟',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                'يشرح لك بأسلوب أستاذ المادة ومن شروحاته. وإذا لم تقتنع، حوّل السؤال إلى الأستاذ نفسه.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14.5, height: 1.7, color: palette.muted),
              ),
              const SizedBox(height: 22),
              if (subjectIsMath && onPick != null)
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (var i = 0; i < _mathIdeas.length; i++)
                      FadeSlideIn(
                        delay: Duration(milliseconds: 120 + i * 80),
                        child: SizedBox(
                          width: 168,
                          child: Pressable(
                            onTap: () => onPick!(_mathIdeas[i].$1),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainer,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: palette.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(_mathIdeas[i].$1, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 8),
                                  Directionality(
                                    textDirection: TextDirection.ltr,
                                    child: MathText(_mathIdeas[i].$2, style: TextStyle(fontSize: 14, color: palette.accentText)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
