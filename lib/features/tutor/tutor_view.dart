import 'package:flutter/material.dart';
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
import '../../widgets/form_page.dart';
import '../../widgets/math_keys.dart';
import '../../widgets/motion.dart';
import '../../widgets/noor_icon.dart';

/// The smart tutor chat: pick a subject, ask, and forward to the teacher.
/// Used as the bottom-bar tab and, with a lesson, as its own page.
class TutorView extends ConsumerStatefulWidget {
  const TutorView({super.key, this.initialSubjectId, this.lessonTitle, this.showBack = false});

  final String? initialSubjectId;
  final String? lessonTitle;
  final bool showBack;

  static const forwardLabel = 'حوّل للأستاذ';
  static const sendTooltip = 'أرسل';
  static const lockedText = 'المدرس الذكي مسكّر لحد ما يخلص الامتحان الشامل.';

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
            content: const Text('خلصت أسئلة اليوم. بترجع بكرا، أو اشترك بالباقة المميّزة لأسئلة أكتر.'),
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
    final tutor = ref.watch(tutorProvider);
    final limit = ref.watch(tutorDailyLimitProvider);
    final left = (limit - ref.read(tutorProvider.notifier).usedToday(DateTime.now())).clamp(0, limit).toInt();
    final thread = subjectId == null ? const <TutorMessage>[] : tutor.thread(subjectId);
    final locked = examRunning(ref);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Row(
            children: [
              if (widget.showBack) ...[const NoorBackButton(), const SizedBox(width: 12)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('المدرس الذكي', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                    Text(
                      widget.lessonTitle == null ? 'باقي $left من $limit أسئلة اليوم' : '${widget.lessonTitle} · باقي $left',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: palette.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 46,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              for (final s in subjects)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(s.title),
                    selected: s.id == subjectId,
                    onSelected: (_) => setState(() => _subjectId = s.id),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: thread.isEmpty
              ? _EmptyThread(
                  subjectIsMath: subjectId?.endsWith('-math') ?? false,
                  onPick: subjectId == null ? null : (q) => _send(subjectId, q),
                )
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  itemCount: thread.length + (_waiting ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (i == thread.length) return const FadeSlideIn(child: _Bubble(fromStudent: false, child: TypingDots()));
                    final m = thread[i];
                    if (m.note) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Text(m.text, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: palette.accentText)),
                      );
                    }
                    final canForward = m.fromStudent && !m.forwarded && i + 1 < thread.length;
                    return Column(
                      crossAxisAlignment: m.fromStudent ? CrossAxisAlignment.start : CrossAxisAlignment.end,
                      children: [
                        FadeSlideIn(
                          key: ValueKey('in-${m.id}'),
                          child: _Bubble(
                            fromStudent: m.fromStudent,
                            child: !m.fromStudent && i == thread.length - 1 && DateTime.now().difference(m.at).inSeconds < 20
                                // The newest answer writes itself out.
                                ? StreamingText(m.text, key: ValueKey(m.id), style: _bubbleText(m.fromStudent))
                                : SelectableText(m.text, style: _bubbleText(m.fromStudent)),
                          ),
                        ),
                        if (canForward)
                          TextButton.icon(
                            onPressed: () => ref.read(tutorProvider.notifier).forward(subjectId!, m),
                            icon: NoorIcon(NoorIcons.forward, size: 16, color: palette.accentText),
                            label: Text(TutorView.forwardLabel, style: TextStyle(fontSize: 13, color: palette.accentText)),
                          ),
                        if (m.forwarded)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text('انبعت للأستاذ ✓', style: TextStyle(fontSize: 12.5, color: palette.muted)),
                          ),
                      ],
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
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          decoration: BoxDecoration(color: scheme.surface, border: Border(top: BorderSide(color: palette.border))),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
            children: [
              IconButton(
                tooltip: 'صوّر المسألة (قريباً)',
                onPressed: null,
                icon: NoorIcon(NoorIcons.camera, size: 22, color: palette.muted.withValues(alpha: 0.5)),
              ),
              if (subjectId != null && !locked && hasMathKeys(subjectKeyOf(subjectId))) ...[
                MathKeyboardButton(open: _mathOpen, onPressed: _toggleMath),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: TextField(
                  controller: _input,
                  focusNode: _focus,
                  onTap: _closeMath,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: subjectId == null || locked ? null : (_) => _send(subjectId),
                  decoration: InputDecoration(
                    hintText: 'اكتب سؤالك…',
                    filled: true,
                    fillColor: scheme.surfaceContainer,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: palette.border)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: palette.border)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                tooltip: TutorView.sendTooltip,
                onPressed: subjectId == null || _waiting || locked ? null : () => _send(subjectId),
                icon: const Icon(Icons.arrow_upward_rounded),
              ),
            ],
          ),
            ],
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

class _EmptyThread extends StatelessWidget {
  const _EmptyThread({required this.subjectIsMath, required this.onPick});

  final bool subjectIsMath;
  final ValueChanged<String>? onPick;

  static const _ideas = ['اشرحلي النهايات', 'كيف بشتق ln x؟', 'شو هي طويلة العدد العقدي؟'];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 20),
        Center(
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(color: scheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(22)),
            alignment: Alignment.center,
            child: NoorIcon(NoorIcons.tutor, size: 36, color: palette.accentText),
          ),
        ),
        const SizedBox(height: 16),
        const Text('اسأل عن أي شي ما فهمته', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(
          'بيشرحلك بأسلوب أستاذ المادة ومن شروحاته. وإذا ما اقتنعت، حوّل السؤال للأستاذ نفسه.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14.5, height: 1.7, color: palette.muted),
        ),
        const SizedBox(height: 18),
        if (subjectIsMath && onPick != null)
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [for (final q in _ideas) ActionChip(label: Text(q), onPressed: () => onPick!(q))],
          ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.fromStudent, required this.child});

  final bool fromStudent;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    // Right to left: the student's messages sit on the start (right) side.
    return Align(
      alignment: fromStudent ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.82),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: fromStudent ? scheme.primary : scheme.surfaceContainer,
            borderRadius: BorderRadiusDirectional.only(
              topStart: const Radius.circular(20),
              topEnd: const Radius.circular(20),
              bottomStart: Radius.circular(fromStudent ? 6 : 20),
              bottomEnd: Radius.circular(fromStudent ? 20 : 6),
            ),
            border: fromStudent ? null : Border.all(color: palette.border),
          ),
          child: child,
        ),
      ),
    );
  }
}

TextStyle _bubbleText(bool fromStudent) =>
    TextStyle(fontSize: 15.5, height: 1.65, color: fromStudent ? Colors.white : null);
