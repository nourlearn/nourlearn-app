import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/billing_state.dart';
import '../../app/learning.dart';
import '../../app/theme.dart';
import '../../core/arabic_text.dart';
import '../../domain/content.dart';
import '../../widgets/noor_icon.dart';
import '../../widgets/segmented.dart';
import '../billing/billing_widgets.dart';
import '../subjects/subject_screen.dart';

/// Guide section 12, screen 10: my notes and my starred lessons.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final favorites = ref.watch(favoritesProvider);
    final notes = ref.watch(progressProvider).notes;
    final ids = _tab == 0 ? favorites : notes.keys.toList();
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            const PageHeader(title: 'مفضّلتي وملاحظاتي'),
            const SizedBox(height: 16),
            NoorSegmented(
              items: [
                SegmentItem('المفضّلة (${favorites.length})', icon: NoorIcons.star),
                SegmentItem('ملاحظاتي (${notes.length})', icon: NoorIcons.books),
              ],
              index: _tab,
              onChanged: (i) => setState(() => _tab = i),
            ),
            const SizedBox(height: 16),
            if (ids.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 30),
                child: Text(
                  _tab == 0
                      ? 'اضغط النجمة في أي درس ليظهر هنا.'
                      : 'اكتب ملاحظاتك تحت الدرس، وستجدها كلها هنا.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, color: palette.muted),
                ),
              ),
            for (final id in ids)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _LessonEntry(lessonId: id, note: _tab == 1 ? notes[id] : null),
              ),
          ],
        ),
      ),
    );
  }
}

class _LessonEntry extends ConsumerWidget {
  const _LessonEntry({required this.lessonId, this.note});

  final String lessonId;
  final String? note;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    final subjectId = subjectIdOfLesson(lessonId);
    final r = ref.watch(subjectProvider(subjectId)).value?.refOf(lessonId);
    if (r == null) return const SizedBox(height: 60, child: AsyncStateView());
    return Material(
      color: scheme.surfaceContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: palette.border)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => openLesson(context, ref, r, subscribed: ref.read(subjectAccessProvider(subjectId))),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${r.subject.title} · ${r.unit.title}', style: TextStyle(fontSize: 12.5, color: palette.accentText)),
              const SizedBox(height: 4),
              Text(r.lesson.title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
              if (note != null) ...[
                const SizedBox(height: 6),
                Text(note!, maxLines: 4, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, height: 1.6, color: palette.muted)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
