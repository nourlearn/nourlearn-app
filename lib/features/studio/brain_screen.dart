import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/backend.dart';
import '../../app/brain_notes_state.dart';
import '../../app/session.dart';
import '../../app/studio_state.dart';
import '../../app/team_state.dart';
import '../../app/theme.dart';
import '../../data/studio/brain_notes.dart';
import '../../domain/billing.dart';
import '../../domain/studio.dart';
import '../../domain/team.dart';
import '../../widgets/noor_fields.dart';
import '../../widgets/noor_icon.dart';
import '../../widgets/segmented.dart';
import '../billing/billing_widgets.dart';

/// «عقل المدرس»: the teacher's files, style, voice, and exercises the tutor
/// generated that wait for the teacher's approval.
class BrainScreen extends ConsumerStatefulWidget {
  const BrainScreen({super.key, this.section});

  /// Inside the teacher dashboard (guide v1.12): show only this part
  /// (0 files, 1 notes, 2 style, 3 voice, 4 generated), without the page.
  final int? section;

  @override
  ConsumerState<BrainScreen> createState() => _BrainScreenState();
}

class _BrainScreenState extends ConsumerState<BrainScreen> {
  int _tab = 0;
  final _fileName = TextEditingController();
  BrainFileKind _kind = BrainFileKind.pdf;
  final _instructions = TextEditingController();
  final _exampleQ = TextEditingController();
  final _exampleA = TextEditingController();
  List<(String, String)> _examples = const [];
  bool _styleLoaded = false;

  @override
  void dispose() {
    for (final c in [_fileName, _instructions, _exampleQ, _exampleA]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final subjectId = ref.watch(studioSubjectProvider);
    final key = subjectKeyOf(subjectId);
    // Real builds load the saved style a moment later; fill it once it arrives.
    final saved = ref.watch(tutorStyleProvider)[key];
    if (!_styleLoaded && (saved != null || ref.read(isDemoProvider))) {
      final style = saved ?? const TutorStyle();
      _instructions.text = style.instructions;
      _examples = style.examples;
      _styleLoaded = true;
    }
    if (widget.section != null) return _part(widget.section!, key, subjectId);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            const PageHeader(
              title: 'عقل المدرس',
              subtitle: 'من هون المدرس الذكي بيتعلّم شروحاتك وأسلوبك. ما في تدريب نموذج جديد: ملفاتك بتتقطّع وبيدوّر فيها لما الطالب يسأل.',
            ),
            const SizedBox(height: 16),
            NoorSegmented(
              items: const [SegmentItem('ملفاتي'), SegmentItem('شروحاتي'), SegmentItem('أسلوبي'), SegmentItem('صوتي'), SegmentItem('تمارين')],
              index: _tab,
              onChanged: (i) => setState(() => _tab = i),
            ),
            const SizedBox(height: 16),
            _part(_tab, key, subjectId),
          ],
        ),
      ),
    );
  }

  Widget _part(int i, String key, String subjectId) => switch (i) {
        0 => _files(key),
        1 => _NotesTab(subjectKey: key),
        2 => _style(key),
        3 => _voice(),
        _ => _generated(subjectId),
      };

  Widget _files(String key) {
    final palette = NoorPalette.of(context);
    if (!ref.watch(isDemoProvider)) {
      return Panel(
        child: Text(
          'رفع الملفات بيشتغل لما ننقل المنصة للخطة المدفوعة (التخزين والسيرفر اللي بيقرا الملفات).\n'
          'لهلق جهّز ملفاتك (نماذج وزارية، صور دفاترك) بمجلد عندك، واكتب شروحاتك بـ «شروحاتي» وعبّي «أسلوبي»: هدول بينحفظوا من هلق.',
          style: TextStyle(fontSize: 14.5, height: 1.7, color: palette.muted),
        ),
      );
    }
    final files = ref.watch(brainFilesProvider).where((f) => f.subjectKey == key).toList();
    final processing = files.any((f) => f.status == BrainFileStatus.processing);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final k in BrainFileKind.values)
              ChoiceChip(label: Text(k.label), selected: k == _kind, onSelected: (_) => setState(() => _kind = k)),
          ],
        ),
        const SizedBox(height: 10),
        NoorTextField(label: 'اسم الملف', controller: _fileName, icon: NoorIcons.file, hint: 'مثلاً: شرح التكامل.pdf'),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: () {
            if (_fileName.text.trim().isEmpty) return;
            ref.read(brainFilesProvider.notifier).add(key, _fileName.text.trim(), _kind);
            _fileName.clear();
          },
          child: const Text('ارفع (تجريبي)'),
        ),
        if (processing) ...[
          const SizedBox(height: 6),
          TextButton(
            onPressed: () => ref.read(brainFilesProvider.notifier).finishProcessing(),
            child: const Text('تجربة: خلّص تجهيز الملفات'),
          ),
        ],
        const SectionLabel('الملفات'),
        if (files.isEmpty) Text('ما رفعت ملفات لهالمادة.', style: TextStyle(color: palette.muted)),
        for (final f in files)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Panel(
              padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
              child: Row(
                children: [
                  NoorIcon(NoorIcons.file, size: 22, color: palette.accentText),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(f.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                        Text('${f.kind.label} · ${shortDate(f.addedAt)}', style: TextStyle(fontSize: 12.5, color: palette.muted)),
                        if (f.problem != null)
                          Text(f.problem!, style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.error)),
                      ],
                    ),
                  ),
                  Tag(
                    f.status.label,
                    color: f.status == BrainFileStatus.problem
                        ? Theme.of(context).colorScheme.error
                        : f.status == BrainFileStatus.ready
                            ? statusColor(context, PaymentStatus.approved)
                            : null,
                  ),
                  IconButton(
                    tooltip: 'شيل',
                    onPressed: () => ref.read(brainFilesProvider.notifier).remove(f.id),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _style(String key) {
    final palette = NoorPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'احكي للمدرس الذكي كيف بتشرح، بكلامك. مثلاً: «بحب ابلّش بالقاعدة»، «بقول يا بطل».',
          style: TextStyle(fontSize: 14, height: 1.6, color: palette.muted),
        ),
        const SizedBox(height: 10),
        NoorTextField(label: 'تعليماتي', controller: _instructions, maxLines: 6),
        const SectionLabel('أمثلة لأجوبة نموذجية'),
        for (final (q, a) in _examples)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Panel(
              padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(q, style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(a, style: TextStyle(fontSize: 14, height: 1.6, color: palette.muted)),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(() => _examples = _examples.where((e) => e.$1 != q).toList()),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
            ),
          ),
        NoorTextField(label: 'سؤال طالب', controller: _exampleQ),
        const SizedBox(height: 8),
        NoorTextField(label: 'جوابك النموذجي', controller: _exampleA, maxLines: 4),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () {
            if (_exampleQ.text.trim().isEmpty || _exampleA.text.trim().isEmpty) return;
            setState(() => _examples = [..._examples, (_exampleQ.text.trim(), _exampleA.text.trim())]);
            _exampleQ.clear();
            _exampleA.clear();
          },
          child: const Text('ضيف المثال'),
        ),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: () async {
            _styleLoaded = true;
            final messenger = ScaffoldMessenger.of(context);
            try {
              await ref.read(tutorStyleProvider.notifier).save(key, TutorStyle(instructions: _instructions.text.trim(), examples: _examples));
              messenger.showSnackBar(const SnackBar(content: Text('انحفظ أسلوبك')));
            } catch (_) {
              messenger.showSnackBar(const SnackBar(content: Text('ما انحفظ، تأكّد من الإنترنت وجرّب كمان مرة')));
            }
          },
          child: const Text('احفظ أسلوبي'),
        ),
      ],
    );
  }

  Widget _voice() {
    final palette = NoorPalette.of(context);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              NoorIcon(NoorIcons.mic, size: 24, color: palette.accentText),
              const SizedBox(width: 10),
              const Text('صوت المدرس', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'منحتاج تسجيل حوالي ٣٠ دقيقة نظيفة بصوتك (أو حسب المزوّد اللي منعتمده)، مع موافقة خطّية منك.\n'
            'بنسخة ٢٠٢٧ المدرس الذكي بيكتب بس، والصوت بينضاف لما يجهز المزوّد.',
            style: TextStyle(fontSize: 14.5, height: 1.7, color: palette.muted),
          ),
          const SizedBox(height: 12),
          const Tag('قريباً'),
        ],
      ),
    );
  }

  Widget _generated(String subjectId) {
    final palette = NoorPalette.of(context);
    final list = ref.watch(generatedExercisesProvider).where((g) => g.subjectId == subjectId).toList();
    if (list.isEmpty) {
      return Text('ما في تمارين بانتظارك. المدرس بيولّد تمارين من ملفاتك لما تجهز.', style: TextStyle(color: palette.muted));
    }
    return Column(
      children: [
        for (final g in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(g.unitTitle, style: TextStyle(fontSize: 12.5, color: palette.accentText)),
                  const SizedBox(height: 4),
                  Text(g.text, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, height: 1.5)),
                  const SizedBox(height: 6),
                  for (var i = 0; i < g.options.length; i++)
                    Text(
                      '${i == g.correct ? '✓' : '•'} ${g.options[i]}',
                      style: TextStyle(fontSize: 14.5, color: i == g.correct ? palette.accentText : null),
                    ),
                  if (g.explanation != null) ...[
                    const SizedBox(height: 6),
                    Text(g.explanation!, style: TextStyle(fontSize: 13.5, height: 1.6, color: palette.muted)),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => ref.read(generatedExercisesProvider.notifier).remove(g.id),
                          child: const Text('شيله'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () async {
                            final s = ref.read(sessionProvider);
                            await ref.read(studioRepositoryProvider).submit(
                                  Submission(
                                    id: '',
                                    kind: SubmissionKind.question,
                                    subjectId: g.subjectId,
                                    authorName: s.profile?.fullName ?? s.user?.displayName ?? 'أستاذ المادة',
                                    createdAt: DateTime.now(),
                                    question: QuestionDraft(
                                      unitId: g.unitId,
                                      unitTitle: g.unitTitle,
                                      text: g.text,
                                      options: g.options,
                                      correct: g.correct,
                                      explanation: g.explanation,
                                    ),
                                  ),
                                );
                            ref.read(generatedExercisesProvider.notifier).remove(g.id);
                            ref.invalidate(submissionsForSubjectProvider);
                            ref.invalidate(pendingSubmissionsProvider);
                          },
                          child: const Text('وافق وابعته للإدارة'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// «شروحاتي» (guide v1.11): written explanations, saved now, searched by the
/// tutor later.
class _NotesTab extends ConsumerStatefulWidget {
  const _NotesTab({required this.subjectKey});

  final String subjectKey;

  @override
  ConsumerState<_NotesTab> createState() => _NotesTabState();
}

class _NotesTabState extends ConsumerState<_NotesTab> {
  final _title = TextEditingController();
  final _unit = TextEditingController();
  final _body = TextEditingController();
  String? _editing;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_title, _unit, _body]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final problem = BrainNote.problem(title: _title.text, unit: _unit.text, body: _body.text);
    setState(() => _error = problem);
    if (problem != null) return;
    final uid = ref.read(sessionProvider).user?.id ?? 'demo';
    setState(() => _saving = true);
    try {
      await ref.read(brainNotesRepositoryProvider).save(
            widget.subjectKey,
            id: _editing,
            title: _title.text,
            unit: _unit.text,
            body: _body.text,
            authorUid: uid,
          );
      ref.invalidate(brainNotesProvider(widget.subjectKey));
      for (final c in [_title, _unit, _body]) {
        c.clear();
      }
      if (mounted) {
        setState(() => _editing = null);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('انحفظ الشرح')));
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'ما انحفظ، جرّب مرة تانية');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _edit(BrainNote n) => setState(() {
        _editing = n.id;
        _title.text = n.title;
        _unit.text = n.unit;
        _body.text = n.body;
        _error = null;
      });

  Future<void> _delete(BrainNote n) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف الشرح؟'),
        content: Text(n.title),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('لا')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('احذف')),
        ],
      ),
    );
    if (sure != true) return;
    await ref.read(brainNotesRepositoryProvider).delete(widget.subjectKey, n.id);
    ref.invalidate(brainNotesProvider(widget.subjectKey));
  }

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final notes = ref.watch(brainNotesProvider(widget.subjectKey)).value ?? const <BrainNote>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'اكتب أو الصق شروحاتك هون: شرح درس، أمثلة محلولة، ملاحظات بتحكيها بالصف. '
          'كل ما كتبت أكتر وبأسلوبك، المدرس الذكي بيشرح متلك أكتر. بينحفظوا من هلق.',
          style: TextStyle(fontSize: 14, height: 1.7, color: palette.muted),
        ),
        const SizedBox(height: 12),
        NoorTextField(label: 'العنوان', controller: _title, hint: 'مثلاً: التكامل بالتجزئة'),
        const SizedBox(height: 10),
        NoorTextField(label: 'الوحدة (اختياري)', controller: _unit, hint: 'مثلاً: الوحدة ٣، التكامل'),
        const SizedBox(height: 10),
        NoorTextField(
          label: 'الشرح',
          controller: _body,
          hint: 'اكتب الشرح متل ما بتحكيه للطلاب…',
          maxLines: 10,
          helperText: 'لحد ${BrainNote.maxBody} حرف',
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_editing == null ? 'احفظ الشرح' : 'احفظ التعديل'),
              ),
            ),
            if (_editing != null) ...[
              const SizedBox(width: 8),
              TextButton(
                onPressed: () => setState(() {
                  _editing = null;
                  for (final c in [_title, _unit, _body]) {
                    c.clear();
                  }
                }),
                child: const Text('إلغاء'),
              ),
            ],
          ],
        ),
        SectionLabel('شروحاتي (${notes.length})'),
        if (notes.isEmpty) Text('لسا ما كتبت شروحات لهالمادة.', style: TextStyle(color: palette.muted)),
        for (final n in notes)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Panel(
              padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(n.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                        if (n.unit.isNotEmpty) Text(n.unit, style: TextStyle(fontSize: 12.5, color: palette.muted)),
                        const SizedBox(height: 4),
                        Text(n.body, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, height: 1.6)),
                      ],
                    ),
                  ),
                  IconButton(tooltip: 'تعديل', icon: const Icon(Icons.edit_rounded, size: 20), onPressed: () => _edit(n)),
                  IconButton(tooltip: 'حذف', icon: const Icon(Icons.delete_outline_rounded, size: 20), onPressed: () => _delete(n)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
