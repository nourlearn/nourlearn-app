import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/learning.dart';
import '../../app/session.dart';
import '../../app/studio_state.dart';
import '../../app/theme.dart';
import '../../core/digits.dart';
import '../../domain/content.dart';
import '../../domain/student_profile.dart';
import '../../domain/studio.dart';
import '../../widgets/form_page.dart';
import '../../widgets/math_keys.dart';
import '../../widgets/noor_fields.dart';
import '../../widgets/noor_icon.dart';
import '../../widgets/segmented.dart';
import '../billing/billing_widgets.dart';

String _authorName(WidgetRef ref, String fallback) {
  final s = ref.read(sessionProvider);
  return s.profile?.fullName ?? s.user?.displayName ?? fallback;
}

/// Loads the subject, then builds the form with its units.
class _WithSubject extends ConsumerWidget {
  const _WithSubject({required this.subjectId, required this.builder});

  final String subjectId;
  final Widget Function(Subject subject) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref.watch(subjectProvider(subjectId)).when(
        loading: () => const Scaffold(body: AsyncStateView()),
        error: (e, _) => Scaffold(body: AsyncStateView(error: e)),
        data: (s) => s == null ? const Scaffold(body: AsyncStateView(error: 'not found')) : builder(s),
      );
}

Widget _formError(BuildContext context, String? error) => error == null
    ? const SizedBox.shrink()
    : Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Text(error, style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 14.5)),
      );

void _sent(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  Navigator.of(context).pop();
}

// ───────────────────────────── Lesson ─────────────────────────────

class LessonFormScreen extends StatelessWidget {
  const LessonFormScreen({super.key, required this.subjectId, this.unitId});

  final String subjectId;

  /// Opened from a unit (guide v1.13): that unit is already chosen.
  final String? unitId;

  static const submitLabel = 'إرسال للموافقة';

  @override
  Widget build(BuildContext context) =>
      _WithSubject(subjectId: subjectId, builder: (subject) => _LessonForm(subject: subject, unitId: unitId));
}

class _LessonForm extends ConsumerStatefulWidget {
  const _LessonForm({required this.subject, this.unitId});

  final Subject subject;
  final String? unitId;

  @override
  ConsumerState<_LessonForm> createState() => _LessonFormState();
}

class _LessonFormState extends ConsumerState<_LessonForm> {
  late Unit? _unit = widget.subject.units.where((u) => u.id == widget.unitId).firstOrNull;
  final _title = TextEditingController();
  final _minutes = TextEditingController();
  final _video = TextEditingController();
  final _file = TextEditingController();
  final List<String> _files = [];
  bool _free = false;
  DateTime? _publishAt;
  String? _error;
  bool _sending = false;

  @override
  void dispose() {
    for (final c in [_title, _minutes, _video, _file]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      initialDate: _publishAt ?? now.add(const Duration(days: 1)),
    );
    if (picked != null) setState(() => _publishAt = DateTime(picked.year, picked.month, picked.day, 8));
  }

  Future<void> _submit() async {
    final unit = _unit;
    final error = unit == null ? 'اختر الوحدة' : validateLessonDraft(title: _title.text, minutes: _minutes.text);
    setState(() => _error = error);
    if (error != null || unit == null) return;
    setState(() => _sending = true);
    final now = DateTime.now();
    await ref.read(studioRepositoryProvider).submit(
          Submission(
            id: '',
            kind: SubmissionKind.lesson,
            subjectId: widget.subject.id,
            authorName: _authorName(ref, widget.subject.teacherName),
            createdAt: now,
            lesson: LessonDraft(
              unitId: unit.id,
              unitTitle: unit.title,
              title: _title.text.trim(),
              minutes: int.parse(_minutes.text.trim()),
              videoId: _video.text.trim().isEmpty ? null : _video.text.trim(),
              isFree: _free,
              attachments: List.of(_files),
              publishAt: _publishAt,
            ),
          ),
        );
    ref.invalidate(submissionsForSubjectProvider);
    ref.invalidate(pendingSubmissionsProvider);
    if (mounted) _sent(context, 'وصل الدرس إلى الإدارة. يُنشر للطلاب بعد الموافقة.');
  }

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final units = widget.subject.units.toList();
    return FormPage(
      children: [
        const SizedBox(height: 14),
        const Text('درس جديد', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(widget.subject.title, style: TextStyle(fontSize: 14.5, color: palette.muted)),
        const SizedBox(height: 18),
        NoorSelectField(
          label: 'الوحدة',
          hint: 'اختر الوحدة',
          icon: NoorIcons.books,
          options: [for (final u in units) u.title],
          value: _unit?.title,
          onSelected: (t) => setState(() => _unit = units.firstWhere((u) => u.title == t)),
        ),
        const SizedBox(height: 12),
        NoorTextField(label: 'عنوان الدرس', controller: _title, hint: 'مثال: الاشتقاق، الجزء الأول'),
        const SizedBox(height: 12),
        NoorTextField(
          label: 'مدة الفيديو (دقيقة)',
          controller: _minutes,
          hint: '25',
          icon: NoorIcons.calendar,
          keyboardType: TextInputType.number,
          inputFormatters: const [DigitsOnlyFormatter(maxLength: 3)],
        ),
        const SizedBox(height: 12),
        NoorTextField(
          label: 'رقم الفيديو على Bunny',
          controller: _video,
          hint: 'يُملأ تلقائياً عند تفعيل الرفع من هنا',
          icon: NoorIcons.camera,
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.right,
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: NoorTextField(label: 'ملف مرفق', controller: _file, hint: 'اسم الملف', icon: NoorIcons.file)),
            const SizedBox(width: 10),
            Padding(
              padding: const EdgeInsets.only(top: 26),
              child: SizedBox(
                width: 88,
                child: OutlinedButton(
                  onPressed: () => setState(() {
                    final name = _file.text.trim();
                    if (name.isNotEmpty) _files.add(name);
                    _file.clear();
                  }),
                  child: const Text('إضافة'),
                ),
              ),
            ),
          ],
        ),
        if (_files.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final f in _files) InputChip(label: Text(f), onDeleted: () => setState(() => _files.remove(f))),
            ],
          ),
        ],
        const SizedBox(height: 12),
        SwitchListTile(
          value: _free,
          onChanged: (v) => setState(() => _free = v),
          contentPadding: EdgeInsets.zero,
          title: const Text('درس مجاني للتجربة'),
          subtitle: Text('يستطيع أي طالب مشاهدته دون اشتراك', style: TextStyle(color: palette.muted)),
        ),
        const SizedBox(height: 4),
        NoorSegmented(
          items: const [SegmentItem('بعد الموافقة'), SegmentItem('بموعد محدد', icon: NoorIcons.calendar)],
          index: _publishAt == null ? 0 : 1,
          onChanged: (i) {
            if (i == 0) {
              setState(() => _publishAt = null);
            } else {
              _pickDate();
            }
          },
        ),
        if (_publishAt != null) ...[
          const SizedBox(height: 8),
          Text('يُنشر يوم ${shortDate(_publishAt!)}', style: TextStyle(fontSize: 14, color: palette.accentText)),
        ],
        _formError(context, _error),
      ],
      actions: [LoadingButton(label: LessonFormScreen.submitLabel, loading: _sending, onPressed: _submit)],
    );
  }
}

// ───────────────────────────── Question ─────────────────────────────

class QuestionFormScreen extends StatelessWidget {
  const QuestionFormScreen({super.key, required this.subjectId, this.unitId});

  final String subjectId;
  final String? unitId;

  @override
  Widget build(BuildContext context) =>
      _WithSubject(subjectId: subjectId, builder: (subject) => _QuestionForm(subject: subject, unitId: unitId));
}

class _QuestionForm extends ConsumerStatefulWidget {
  const _QuestionForm({required this.subject, this.unitId});

  final Subject subject;
  final String? unitId;

  @override
  ConsumerState<_QuestionForm> createState() => _QuestionFormState();
}

class _QuestionFormState extends ConsumerState<_QuestionForm> {
  static const _letters = ['أ', 'ب', 'ج', 'د'];
  late Unit? _unit = widget.subject.units.where((u) => u.id == widget.unitId).firstOrNull;
  final _text = TextEditingController();
  final _explanation = TextEditingController();
  final _options = List.generate(4, (_) => TextEditingController());
  int? _correct;
  String? _error;
  bool _sending = false;

  /// The field the symbols keyboard writes into: the last one touched.
  late TextEditingController _active = _text;

  @override
  void initState() {
    super.initState();
    for (final c in [_text, ..._options, _explanation]) {
      c.addListener(() {
        if (_active != c && c.selection.isValid && mounted) setState(() => _active = c);
      });
    }
  }

  Widget _keys() {
    final key = subjectKeyOf(widget.subject.id);
    if (!hasMathKeys(key)) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: MathKeysBar(controller: _active, subjectKey: key),
    );
  }

  @override
  void dispose() {
    _text.dispose();
    _explanation.dispose();
    for (final c in _options) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final unit = _unit;
    final options = [for (final c in _options) c.text.trim()];
    final error = unit == null
        ? 'اختر الوحدة'
        : validateQuestionDraft(text: _text.text, options: options, correct: _correct);
    setState(() => _error = error);
    if (error != null || unit == null) return;
    setState(() => _sending = true);
    await ref.read(studioRepositoryProvider).submit(
          Submission(
            id: '',
            kind: SubmissionKind.question,
            subjectId: widget.subject.id,
            authorName: _authorName(ref, widget.subject.teacherName),
            createdAt: DateTime.now(),
            question: QuestionDraft(
              unitId: unit.id,
              unitTitle: unit.title,
              text: _text.text.trim(),
              options: options,
              correct: _correct!,
              explanation: _explanation.text.trim().isEmpty ? null : _explanation.text.trim(),
            ),
          ),
        );
    ref.invalidate(submissionsForSubjectProvider);
    ref.invalidate(pendingSubmissionsProvider);
    if (mounted) _sent(context, 'وصل السؤال إلى الإدارة. يُضاف إلى اختبار الوحدة بعد الموافقة.');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    final units = widget.subject.units.toList();
    return FormPage(
      children: [
        const SizedBox(height: 14),
        const Text('سؤال جديد', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text('${widget.subject.title} · اختيار من متعدد', style: TextStyle(fontSize: 14.5, color: palette.muted)),
        const SizedBox(height: 18),
        NoorSelectField(
          label: 'الوحدة',
          hint: 'اختر الوحدة',
          icon: NoorIcons.books,
          options: [for (final u in units) u.title],
          value: _unit?.title,
          onSelected: (t) => setState(() => _unit = units.firstWhere((u) => u.title == t)),
        ),
        const SizedBox(height: 12),
        NoorTextField(label: 'نص السؤال', controller: _text, hint: 'اكتب السؤال', maxLines: 4),
        _keys(),
        const SizedBox(height: 6),
        Text('اكتب الخيارات واضغط على دائرة الإجابة الصحيحة.', style: TextStyle(fontSize: 13.5, color: palette.muted)),
        for (var i = 0; i < 4; i++) ...[
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: NoorTextField(label: 'الخيار ${_letters[i]}', controller: _options[i])),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(top: 28),
                child: IconButton(
                  tooltip: 'الإجابة الصحيحة',
                  onPressed: () => setState(() => _correct = i),
                  icon: Icon(
                    _correct == i ? Icons.check_circle_rounded : Icons.radio_button_off_rounded,
                    color: _correct == i ? scheme.primary : palette.muted,
                    size: 28,
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        NoorTextField(
          label: 'الشرح (يراه الطالب بعد التسليم)',
          controller: _explanation,
          hint: 'اختياري لكنه يُحدث فرقاً كبيراً',
          maxLines: 4,
        ),
        _keys(),
        _formError(context, _error),
      ],
      actions: [LoadingButton(label: LessonFormScreen.submitLabel, loading: _sending, onPressed: _submit)],
    );
  }
}

// ───────────────────────────── Announcement ─────────────────────────────

/// Teachers announce to their subject's students (reviewed first); the
/// administration announces to everyone, a subject or a governorate.
class AnnounceFormScreen extends ConsumerStatefulWidget {
  const AnnounceFormScreen({super.key, this.subjectId});

  /// Set for a teacher; null for the administration.
  final String? subjectId;

  @override
  ConsumerState<AnnounceFormScreen> createState() => _AnnounceFormScreenState();
}

class _AnnounceFormScreenState extends ConsumerState<AnnounceFormScreen> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  Audience _audience = Audience.all;
  String? _target;
  String? _error;
  bool _sending = false;

  bool get _admin => widget.subjectId == null;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _submit(List<Subject> subjects) async {
    String? error;
    if (_title.text.trim().length < 3) error = 'اكتب عنوان الإعلان';
    if (error == null && _body.text.trim().length < 5) error = 'اكتب نص الإعلان';
    if (error == null && _admin && _audience != Audience.all && _target == null) error = 'حدّد لمن الإعلان';
    setState(() => _error = error);
    if (error != null) return;
    setState(() => _sending = true);
    final repo = ref.read(studioRepositoryProvider);
    final now = DateTime.now();
    final announcement = Announcement(
      id: 'ann-${now.microsecondsSinceEpoch}',
      title: _title.text.trim(),
      body: _body.text.trim(),
      audience: _admin ? _audience : Audience.subject,
      target: _admin ? (_audience == Audience.all ? null : _target) : widget.subjectId,
      authorName: _admin ? 'إدارة المنصة' : _authorName(ref, 'أستاذ المادة'),
      createdAt: now,
    );
    if (_admin) {
      await repo.publishAnnouncement(announcement);
      ref.invalidate(announcementsProvider);
      if (mounted) _sent(context, 'نُشر الإعلان');
    } else {
      await repo.submit(
        Submission(
          id: '',
          kind: SubmissionKind.announcement,
          subjectId: widget.subjectId!,
          authorName: announcement.authorName,
          createdAt: now,
          announcement: announcement,
        ),
      );
      ref.invalidate(submissionsForSubjectProvider);
      ref.invalidate(pendingSubmissionsProvider);
      if (mounted) _sent(context, 'وصل الإعلان إلى الإدارة للموافقة');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final subjects = ref.watch(subjectsProvider(ref.watch(selectedTrackProvider))).value ?? const <Subject>[];
    return FormPage(
      children: [
        const SizedBox(height: 14),
        const Text('إعلان جديد', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(
          _admin ? 'يصل كإشعار للطلاب الذين تختارهم.' : 'يصل إلى طلاب مادتك بعد موافقة الإدارة.',
          style: TextStyle(fontSize: 14.5, color: palette.muted),
        ),
        const SizedBox(height: 18),
        if (_admin) ...[
          NoorSegmented(
            items: [for (final a in Audience.values) SegmentItem(a.label)],
            index: _audience.index,
            onChanged: (i) => setState(() {
              _audience = Audience.values[i];
              _target = null;
            }),
          ),
          if (_audience == Audience.subject) ...[
            const SizedBox(height: 12),
            NoorSelectField(
              label: 'المادة',
              hint: 'اختر المادة',
              icon: NoorIcons.books,
              options: [for (final s in subjects) s.title],
              value: subjects.where((s) => s.id == _target).map((s) => s.title).firstOrNullSafe,
              onSelected: (t) => setState(() => _target = subjects.firstWhere((s) => s.title == t).id),
            ),
          ],
          if (_audience == Audience.governorate) ...[
            const SizedBox(height: 12),
            NoorSelectField(
              label: 'المحافظة',
              hint: 'اختر المحافظة',
              icon: NoorIcons.mapPin,
              options: StudentProfile.governorates,
              value: _target,
              onSelected: (g) => setState(() => _target = g),
            ),
          ],
          const SizedBox(height: 12),
        ],
        NoorTextField(label: 'العنوان', controller: _title, icon: NoorIcons.bell),
        const SizedBox(height: 12),
        NoorTextField(label: 'النص', controller: _body, maxLines: 5),
        _formError(context, _error),
      ],
      actions: [
        LoadingButton(
          label: _admin ? 'نشر' : LessonFormScreen.submitLabel,
          loading: _sending,
          onPressed: () => _submit(subjects),
        ),
      ],
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNullSafe => isEmpty ? null : first;
}
