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
import 'curriculum_view.dart' show askForText;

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
  final _instructions = TextEditingController();
  final _exampleQ = TextEditingController();
  final _exampleA = TextEditingController();
  List<(String, String)> _examples = const [];
  bool _styleLoaded = false;

  @override
  void dispose() {
    for (final c in [_instructions, _exampleQ, _exampleA]) {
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
              title: 'المدرس الذكي',
              subtitle: 'من هنا يتعلّم المدرس الذكي شروحاتك وأسلوبك: يقرأ صورك وملفاتك، ويبحث فيها عندما يسأل الطالب.',
            ),
            const SizedBox(height: 16),
            NoorSegmented(
              items: const [SegmentItem('المعرفة'), SegmentItem('الشروحات'), SegmentItem('الأسلوب'), SegmentItem('الصوت'), SegmentItem('التمارين')],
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

  /// Real builds can't store pictures and files until Storage is on (the
  /// paid plan); the demo pretends.
  Future<void> _upload(String key, BrainFileKind kind, String what) async {
    if (!ref.read(isDemoProvider)) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('رفع $what'),
          content: const Text(
            'يتفعّل رفع الصور والملفات عند تشغيل التخزين في الخطة المدفوعة. '
            'إلى ذلك الحين جهّز ملفاتك في مجلد عندك، واكتب شروحاتك في «الشروحات» وعبّئ «الأسلوب»، فهذه تُحفظ من الآن.',
            style: TextStyle(height: 1.7),
          ),
          actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('حسناً'))],
        ),
      );
      return;
    }
    final name = await askForText(context, title: 'رفع $what (تجريبي)', hint: 'اسم الملف', action: 'رفع');
    if (name != null) ref.read(brainFilesProvider.notifier).add(key, name, kind);
  }

  Widget _files(String key) {
    final palette = NoorPalette.of(context);
    final files = ref.watch(brainFilesProvider).where((f) => f.subjectKey == key).toList();
    final processing = files.any((f) => f.status == BrainFileStatus.processing);
    final cards = [
      (Icons.photo_camera_rounded, NoorColors.blue, 'صور مسائل وحلول', 'صوّر دفترك أو أوراقك بالكاميرا أو اخترها من المعرض.', BrainFileKind.handwritten),
      (Icons.picture_as_pdf_rounded, NoorColors.red, 'ملفات PDF وWord', 'نوطاتك وملخصاتك كما هي، مع الرموز الرياضية.', BrainFileKind.pdf),
      (Icons.history_edu_rounded, NoorColors.orange, 'دورات سابقة', 'أسئلة الدورات الوزارية وحلولها.', BrainFileKind.ministry),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'أعطِ المدرس الذكي معرفتك كما هي: صوراً وملفات ودورات. لا حاجة لكتابة المسائل والرموز بيدك.',
          style: TextStyle(fontSize: 14.5, height: 1.7, color: palette.muted),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, box) {
            final perRow = box.maxWidth >= 720 ? 3 : 1;
            const gap = 12.0;
            final w = (box.maxWidth - gap * (perRow - 1)) / perRow;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final (icon, color, title, line, kind) in cards)
                  SizedBox(
                    width: w,
                    child: _UploadCard(
                      icon: icon,
                      color: color,
                      title: title,
                      line: line,
                      count: files.where((f) => f.kind == kind).length,
                      onTap: () => _upload(key, kind, title),
                    ),
                  ),
              ],
            );
          },
        ),
        if (processing) ...[
          const SizedBox(height: 6),
          TextButton(
            onPressed: () => ref.read(brainFilesProvider.notifier).finishProcessing(),
            child: const Text('تجربة: إنهاء تجهيز الملفات'),
          ),
        ],
        SectionLabel('ما رفعته (${files.length})'),
        if (files.isEmpty) Text('لم ترفع شيئاً لهذه المادة بعد.', style: TextStyle(color: palette.muted)),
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
                    tooltip: 'حذف',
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
          'أخبر المدرس الذكي كيف تشرح، بكلماتك. مثلاً: «أبدأ بالقاعدة ثم المثال»، «أنادي الطالب: يا بطل».',
          style: TextStyle(fontSize: 14, height: 1.6, color: palette.muted),
        ),
        const SizedBox(height: 12),
        _UploadCard(
          icon: Icons.document_scanner_rounded,
          color: NoorColors.violet,
          title: 'صوّر ورقة تعليماتك',
          line: 'اكتب أسلوبك على ورقة وصوّرها بدل الكتابة هنا.',
          count: ref.watch(brainFilesProvider).where((f) => f.subjectKey == key && f.kind == BrainFileKind.style).length,
          onTap: () => _upload(key, BrainFileKind.style, 'ورقة التعليمات'),
        ),
        const SizedBox(height: 14),
        NoorTextField(label: 'أو اكتب تعليماتك', controller: _instructions, maxLines: 6),
        const SectionLabel('أمثلة لإجابات نموذجية'),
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
        NoorTextField(label: 'إجابتك النموذجية', controller: _exampleA, maxLines: 4),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () {
            if (_exampleQ.text.trim().isEmpty || _exampleA.text.trim().isEmpty) return;
            setState(() => _examples = [..._examples, (_exampleQ.text.trim(), _exampleA.text.trim())]);
            _exampleQ.clear();
            _exampleA.clear();
          },
          child: const Text('أضف المثال'),
        ),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: () async {
            _styleLoaded = true;
            final messenger = ScaffoldMessenger.of(context);
            try {
              await ref.read(tutorStyleProvider.notifier).save(key, TutorStyle(instructions: _instructions.text.trim(), examples: _examples));
              messenger.showSnackBar(const SnackBar(content: Text('حُفظ أسلوبك')));
            } catch (_) {
              messenger.showSnackBar(const SnackBar(content: Text('لم يُحفظ. تأكّد من الاتصال بالإنترنت وحاول مرة أخرى.')));
            }
          },
          child: const Text('احفظ الأسلوب'),
        ),
      ],
    );
  }

  Widget _voice() {
    final palette = NoorPalette.of(context);
    const steps = [
      ('الموافقة', 'موافقة خطية منك على استخدام صوتك في المنصة فقط.'),
      ('التسجيل', 'نحو ٣٠ دقيقة بصوتك في غرفة هادئة، تقرأ فيها شروحات عادية.'),
      ('الرفع', 'ترفع التسجيل من هنا، ويُجهَّز الصوت المستنسخ خلال أيام.'),
      ('التجربة', 'تسمع عينة وتوافق عليها قبل أن يسمعها الطلاب.'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel(
          highlight: true,
          child: Row(
            children: [
              NoorIcon(NoorIcons.mic, size: 28, color: palette.accentText),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'صوتك للمدرس الذكي: يشرح للطالب بصوتك أنت.',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.5),
                ),
              ),
              const Tag('قريباً'),
            ],
          ),
        ),
        const SectionLabel('الخطوات'),
        for (var i = 0; i < steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: NoorColors.violet.withValues(alpha: 0.16),
                  child: Text('${i + 1}', style: const TextStyle(fontWeight: FontWeight.w700, color: NoorColors.violet)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(steps[i].$1, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                      Text(steps[i].$2, style: TextStyle(fontSize: 13.5, height: 1.6, color: palette.muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 6),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
          onPressed: () => _upload(subjectKeyOf(ref.read(studioSubjectProvider)), BrainFileKind.voice, 'تسجيل الصوت'),
          icon: const Icon(Icons.upload_rounded),
          label: const Text('رفع تسجيل الصوت'),
        ),
        const SizedBox(height: 8),
        Text(
          'في نسخة ٢٠٢٧ يكتب المدرس الذكي فقط، ويُضاف الصوت عند تجهيز مزوّد الاستنساخ.',
          style: TextStyle(fontSize: 12.5, color: palette.muted),
        ),
      ],
    );
  }

  Widget _generated(String subjectId) {
    final palette = NoorPalette.of(context);
    final list = ref.watch(generatedExercisesProvider).where((g) => g.subjectId == subjectId).toList();
    if (list.isEmpty) {
      return Text('لا توجد تمارين بانتظارك. يولّد المدرس الذكي تمارين من ملفاتك عندما تجهز.', style: TextStyle(color: palette.muted));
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
                          child: const Text('احذفه'),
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
                          child: const Text('موافقة وإرسال للإدارة'),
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
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('حُفظ الشرح')));
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'لم يُحفظ، حاول مرة أخرى.');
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
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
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
          'اكتب أو الصق شروحاتك هنا: شرح درس، أمثلة محلولة، ملاحظات تقولها في الصف. '
          'كلما كتبت أكثر وبأسلوبك، شرح المدرس الذكي مثلك أكثر. تُحفظ من الآن.',
          style: TextStyle(fontSize: 14, height: 1.7, color: palette.muted),
        ),
        const SizedBox(height: 12),
        NoorTextField(label: 'العنوان', controller: _title, hint: 'مثال: التكامل بالتجزئة'),
        const SizedBox(height: 10),
        NoorTextField(label: 'الوحدة (اختياري)', controller: _unit, hint: 'مثال: الوحدة ٣، التكامل'),
        const SizedBox(height: 10),
        NoorTextField(
          label: 'الشرح',
          controller: _body,
          hint: 'اكتب الشرح كما تقوله للطلاب…',
          maxLines: 10,
          helperText: 'حتى ${BrainNote.maxBody} حرف',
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
        SectionLabel('الشروحات (${notes.length})'),
        if (notes.isEmpty) Text('لم تكتب شروحات لهذه المادة بعد.', style: TextStyle(color: palette.muted)),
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

/// A big tap target for one kind of material (guide v1.13).
class _UploadCard extends StatelessWidget {
  const _UploadCard({required this.icon, required this.color, required this.title, required this.line, required this.count, required this.onTap});

  final IconData icon;
  final Color color;
  final String title;
  final String line;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    return Material(
      color: scheme.surfaceContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: color.withValues(alpha: 0.45))),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(15)),
                child: Icon(icon, color: color, size: 27),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(line, style: TextStyle(fontSize: 12.5, height: 1.5, color: palette.muted)),
                    if (count > 0) ...[
                      const SizedBox(height: 4),
                      Text('$count مرفوع', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
                    ],
                  ],
                ),
              ),
              Icon(Icons.add_circle_rounded, color: color, size: 28),
            ],
          ),
        ),
      ),
    );
  }
}
