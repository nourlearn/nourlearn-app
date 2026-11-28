import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/billing_state.dart';
import '../../app/device_state.dart';
import '../../app/learning.dart';
import '../../app/support_state.dart';
import '../../app/theme.dart';
import '../../domain/content.dart';
import '../../domain/video.dart';
import '../../widgets/form_page.dart';
import '../../widgets/noor_icon.dart';
import '../../widgets/segmented.dart';
import '../subjects/locked_sheet.dart';

/// One lesson: the video, its files, the student's notes, and moving on.
class LessonScreen extends ConsumerStatefulWidget {
  const LessonScreen({super.key, required this.subjectId, required this.lessonId});

  final String subjectId;
  final String lessonId;

  static const doneLabel = 'أنهيت الدرس';
  static const favoriteLabel = 'إضافة إلى المفضّلة';
  static const downloadLabel = 'تنزيل الفيديو للمشاهدة دون إنترنت';
  static const askLabel = 'لم تفهم هذا الجزء؟ اسأل المدرس الذكي';
  static const nextLabel = 'الدرس التالي';

  @override
  ConsumerState<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends ConsumerState<LessonScreen> {
  int _tab = 0;
  final _notes = TextEditingController();
  bool _notesLoaded = false;

  @override
  void initState() {
    super.initState();
    // Remember where the student is, for "تابع التعلّم" on the home tab.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(progressProvider.notifier).opened(subjectId: widget.subjectId, lessonId: widget.lessonId);
      }
    });
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  /// Asks for a playback ticket (guide v1.11). Until the server is live the
  /// answer says why there is no video, in words the student understands.
  Future<void> _play(LessonRef r, bool subscribed) async {
    if (!subscribed && !r.lesson.isFree) {
      _snack(VideoUnavailable.locked.message);
      return;
    }
    final deviceId = await ref.read(deviceIdStoreProvider).id();
    final answer = await ref.read(videoGateProvider).ticket(
          lessonId: r.lesson.id,
          videoId: r.lesson.videoId,
          deviceId: deviceId,
        );
    if (!mounted) return;
    if (answer.ticket == null) {
      _snack((answer.reason ?? VideoUnavailable.serverPending).message);
      return;
    }
    _snack('الفيديو جاهز');
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final subject = ref.watch(subjectProvider(widget.subjectId));
    return Scaffold(
      body: SafeArea(
        child: subject.when(
          loading: () => const AsyncStateView(),
          error: (e, _) => AsyncStateView(error: e),
          data: (s) {
            final r = s?.refOf(widget.lessonId);
            return r == null ? const AsyncStateView(error: 'not found') : _body(r);
          },
        ),
      ),
    );
  }

  Widget _body(LessonRef r) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    final progress = ref.watch(progressProvider);
    final subscribed = ref.watch(subjectAccessProvider(r.subject.id));
    final done = progress.isDone(r.lesson.id);
    final favorite = ref.watch(favoritesProvider).contains(r.lesson.id);
    final next = r.subject.nextAfter(r.lesson.id);

    if (!_notesLoaded) {
      _notes.text = progress.notes[r.lesson.id] ?? '';
      _notesLoaded = true;
    }

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              _VideoArea(onPlay: () => _play(r, subscribed)),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${r.subject.title} · ${r.unit.title} · الدرس ${r.index}',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: palette.accentText),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            r.lesson.title,
                            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, height: 1.35),
                          ),
                        ),
                        IconButton(
                          tooltip: favorite ? 'إزالة من المفضّلة' : LessonScreen.favoriteLabel,
                          onPressed: () => ref.read(favoritesProvider.notifier).toggle(r.lesson.id),
                          icon: NoorIcon(
                            NoorIcons.star,
                            size: 24,
                            color: favorite ? palette.accentText : palette.muted,
                            accent: favorite ? palette.accentText : null,
                            fillOpacity: favorite ? 0.9 : 0,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${r.subject.teacherName} · ${r.lesson.minutes} دقيقة',
                      style: TextStyle(fontSize: 13.5, color: palette.muted),
                    ),
                    const SizedBox(height: 18),
                    NoorSegmented(
                      items: const [
                        SegmentItem('الملفات', icon: NoorIcons.file),
                        SegmentItem('ملاحظاتي', icon: NoorIcons.books),
                        SegmentItem('اسأل المدرس', icon: NoorIcons.tutor),
                      ],
                      index: _tab,
                      onChanged: (i) => setState(() => _tab = i),
                    ),
                    const SizedBox(height: 14),
                    if (_tab == 0) ..._files(r, scheme, palette),
                    if (_tab == 1) ..._notesTab(r, scheme, palette),
                    if (_tab == 2) ...[
                      Text(
                        'اسأل عن أي شيء لم تفهمه في هذا الدرس، ويجيبك المدرس الذكي بأسلوب أستاذك.',
                        style: TextStyle(fontSize: 15, height: 1.7, color: palette.muted),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => context.push(
                          '/tutor?subject=${r.subject.id}&lesson=${Uri.encodeQueryComponent(r.lesson.title)}',
                        ),
                        icon: NoorIcon(NoorIcons.tutor, size: 20, color: scheme.onPrimary, fillOpacity: 0),
                        label: const Text(LessonScreen.askLabel),
                      ),
                    ],
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
          decoration: BoxDecoration(
            color: scheme.surface,
            border: Border(top: BorderSide(color: palette.border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => ref.read(progressProvider.notifier).setDone(r.lesson.id, !done),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    side: BorderSide(color: done ? scheme.primary : palette.border),
                  ),
                  icon: NoorIcon(
                    NoorIcons.check,
                    size: 20,
                    color: done ? palette.accentText : palette.muted,
                    fillOpacity: done ? 0.45 : 0,
                  ),
                  label: Text(done ? 'انتهى ✓' : LessonScreen.doneLabel, style: const TextStyle(fontSize: 15)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: next == null
                      ? null
                      : () {
                          ref.read(progressProvider.notifier).setDone(r.lesson.id, true);
                          if (canOpenLesson(next.lesson, subscribed: subscribed)) {
                            context.pushReplacement('/lesson/${next.subject.id}/${next.lesson.id}');
                          } else {
                            showLockedSheet(context, ref, subjectId: next.subject.id);
                          }
                        },
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  child: Text(next == null ? 'آخر درس' : LessonScreen.nextLabel, style: const TextStyle(fontSize: 15)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _files(LessonRef r, ColorScheme scheme, NoorPalette palette) {
    final downloaded = ref.watch(downloadsProvider).containsKey(r.lesson.id);
    final download = Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: OutlinedButton.icon(
        onPressed: () {
          final d = ref.read(downloadsProvider.notifier);
          if (downloaded) {
            d.remove(r.lesson.id);
          } else {
            d.download(r.lesson.id, r.lesson.minutes);
            _snack('نُزّل الفيديو (تجريبي). تجده في الإعدادات ← التنزيلات');
          }
        },
        icon: NoorIcon(NoorIcons.download, size: 19, color: downloaded ? palette.accentText : null),
        label: Text(downloaded ? 'منزّل ✓ · اضغط لحذفه' : '${LessonScreen.downloadLabel} (${r.lesson.minutes * 9} ميغا)'),
      ),
    );
    if (r.lesson.attachments.isEmpty) {
      return [download, Text('لا توجد ملفات لهذا الدرس.', style: TextStyle(color: palette.muted))];
    }
    return [
      download,
      for (final a in r.lesson.attachments)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Material(
            color: scheme.surfaceContainer,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: palette.border)),
            child: ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              leading: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: scheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(12)),
                alignment: Alignment.center,
                child: NoorIcon(NoorIcons.file, size: 21, color: palette.accentText),
              ),
              title: Text(a.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              subtitle: Text('PDF · ${a.sizeLabel}', style: TextStyle(fontSize: 12.5, color: palette.muted)),
              trailing: NoorIcon(NoorIcons.download, size: 21, color: palette.muted, semanticLabel: 'تنزيل'),
              onTap: () => _snack('يعمل فتح الملفات وتنزيلها عند ربط التخزين'),
            ),
          ),
        ),
    ];
  }

  List<Widget> _notesTab(LessonRef r, ColorScheme scheme, NoorPalette palette) {
    return [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: palette.border),
        ),
        child: TextField(
          controller: _notes,
          minLines: 5,
          maxLines: 10,
          style: const TextStyle(fontSize: 15.5, height: 1.6),
          decoration: InputDecoration.collapsed(
            hintText: 'اكتب ملاحظاتك على هذا الدرس…',
            hintStyle: TextStyle(color: palette.muted.withValues(alpha: 0.7)),
          ),
        ),
      ),
      const SizedBox(height: 10),
      Align(
        alignment: AlignmentDirectional.centerEnd,
        child: TextButton(
          onPressed: () {
            ref.read(progressProvider.notifier).saveNote(r.lesson.id, _notes.text);
            FocusScope.of(context).unfocus();
            _snack('حُفظت الملاحظات');
          },
          child: Text('حفظ', style: TextStyle(fontWeight: FontWeight.w700, color: palette.accentText)),
        ),
      ),
    ];
  }
}

class _VideoArea extends StatelessWidget {
  const _VideoArea({required this.onPlay});

  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Container(
        color: const Color(0xFF151C26),
        child: Stack(
          children: [
            const PositionedDirectional(top: 10, start: 10, child: NoorBackButton()),
            Center(
              child: Semantics(
                button: true,
                label: 'تشغيل الدرس',
                child: Material(
                  color: scheme.primary,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onPlay,
                    child: const SizedBox(
                      width: 64,
                      height: 64,
                      child: Icon(Icons.play_arrow_rounded, size: 34, color: Color(0xFF1E2733), textDirection: TextDirection.ltr),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
