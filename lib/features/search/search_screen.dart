import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/billing_state.dart';
import '../../app/learning.dart';
import '../../app/theme.dart';
import '../../core/arabic_text.dart';
import '../../domain/content.dart';
import '../../widgets/form_page.dart';
import '../../widgets/noor_icon.dart';
import '../billing/billing_widgets.dart';
import '../subjects/subject_screen.dart';

/// Guide section 6: the student types «الاشتقاق» and gets the lessons and files.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  static const hint = 'ابحث عن درس أو ملف…';

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    final subjects = ref.watch(subjectsProvider(ref.watch(selectedTrackProvider))).value ?? const <Subject>[];
    final q = _query.text;
    final lessons = <LessonRef>[];
    final files = <(LessonRef, Attachment)>[];
    if (normalizeArabic(q).length >= 2) {
      for (final s in subjects) {
        for (final r in s.lessonRefs) {
          if (matchesQuery('${r.lesson.title} ${r.unit.title} ${r.section.title} ${s.title}', q)) lessons.add(r);
          for (final a in r.lesson.attachments) {
            if (matchesQuery('${a.title} ${r.lesson.title}', q)) files.add((r, a));
          }
        }
      }
    }

    void open(LessonRef r) => openLesson(context, ref, r, subscribed: ref.read(subjectAccessProvider(r.subject.id)));

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  const NoorBackButton(),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _query,
                      autofocus: true,
                      onChanged: (_) => setState(() {}),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: SearchScreen.hint,
                        filled: true,
                        fillColor: scheme.surfaceContainer,
                        prefixIcon: Padding(
                          padding: const EdgeInsets.all(12),
                          child: NoorIcon(NoorIcons.search, size: 20, color: palette.muted),
                        ),
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: palette.border)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: palette.border)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  if (normalizeArabic(q).length < 2)
                    Padding(
                      padding: const EdgeInsets.only(top: 30),
                      child: Text(
                        'اكتب حرفين أو أكثر. البحث في مواد المسار الذي اخترته.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: palette.muted),
                      ),
                    )
                  else if (lessons.isEmpty && files.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 30),
                      child: Text('لم نجد شيئاً. جرّب كلمة أخرى.', textAlign: TextAlign.center, style: TextStyle(color: palette.muted)),
                    ),
                  if (lessons.isNotEmpty) ...[
                    SectionLabel('الدروس (${lessons.length})'),
                    for (final r in lessons.take(40))
                      _ResultTile(
                        icon: NoorIcons.books,
                        title: r.lesson.title,
                        subtitle: '${r.subject.title} · ${r.unit.title}',
                        onTap: () => open(r),
                      ),
                  ],
                  if (files.isNotEmpty) ...[
                    SectionLabel('الملفات (${files.length})'),
                    for (final (r, a) in files.take(40))
                      _ResultTile(
                        icon: NoorIcons.file,
                        title: a.title,
                        subtitle: '${r.lesson.title} · ${a.sizeLabel}',
                        onTap: () => open(r),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.icon, required this.title, required this.subtitle, required this.onTap});

  final NoorIcons icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            NoorIcon(icon, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  Text(subtitle, style: TextStyle(fontSize: 13, color: palette.muted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
