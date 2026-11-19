import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../../app/learning.dart';
import '../../app/notices_state.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../domain/content.dart';
import '../../widgets/noor_icon.dart';
import '../../widgets/progress.dart';
import '../subjects/subjects_tab.dart';

/// The first tab. Real lessons, progress and the exam countdown fill in as
/// the content and the backend arrive; until then each card says what's next.
class HomeTab extends ConsumerWidget {
  const HomeTab({super.key, required this.onOpenTab});

  /// Switches the bottom bar tab (1 subjects, 3 tutor…).
  final ValueChanged<int> onOpenTab;

  static String greeting(DateTime now) => now.hour < 12 ? 'صباح الخير' : 'مسا الخير';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(sessionProvider).profile;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = NoorPalette.of(context);
    final firstName = profile?.firstName ?? '';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 23,
              backgroundColor: scheme.surfaceContainerHigh,
              child: Text(
                firstName.isEmpty ? '؟' : firstName.characters.first,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: palette.accentText),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(greeting(DateTime.now()), style: TextStyle(fontSize: 13.5, color: palette.muted)),
                  Text(firstName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            Badge(
              isLabelVisible: ref.watch(unreadNoticesProvider) > 0,
              label: Text('${ref.watch(unreadNoticesProvider)}'),
              child: _SquareButton(icon: NoorIcons.bell, label: 'الإشعارات', onTap: () => context.push('/notifications')),
            ),
          ],
        ),
        const SizedBox(height: 18),
        _SearchBox(onTap: () => context.push('/search')),
        const SizedBox(height: 22),
        Text('تابع التعلّم', style: theme.textTheme.titleMedium?.copyWith(fontSize: 17)),
        const SizedBox(height: 12),
        const _ContinueCard(),
        const SizedBox(height: 14),
        Material(
          color: scheme.surfaceContainerHigh,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: palette.border),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => onOpenTab(3),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(14)),
                    alignment: Alignment.center,
                    child: NoorIcon(NoorIcons.tutor, size: 24, color: scheme.onPrimary, fillOpacity: 0),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('المدرس الذكي', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 3),
                        Text(
                          'صوّر المسألة، وبيشرحلك بأسلوب أستاذك',
                          style: TextStyle(fontSize: 13, color: palette.muted),
                        ),
                      ],
                    ),
                  ),
                  NoorIcon(NoorIcons.forward, size: 18, color: palette.muted),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(child: Text('موادّك', style: theme.textTheme.titleMedium?.copyWith(fontSize: 17))),
            TextButton(
              onPressed: () => onOpenTab(1),
              child: Text('عرض الكل', style: TextStyle(fontWeight: FontWeight.w700, color: palette.accentText)),
            ),
          ],
        ),
        ref.watch(subjectsProvider(ref.watch(selectedTrackProvider))).when(
              data: (subjects) => Column(
                children: [
                  for (final s in subjects.take(3))
                    Padding(padding: const EdgeInsets.only(bottom: 12), child: SubjectCard(subject: s)),
                ],
              ),
              loading: () => const SizedBox(height: 80),
              error: (e, st) => const SizedBox(height: 80),
            ),
      ],
    );
  }
}

class _SquareButton extends StatelessWidget {
  const _SquareButton({required this.icon, required this.label, required this.onTap});

  final NoorIcons icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: scheme.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: scheme.outline),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(width: 46, height: 46, child: Center(child: NoorIcon(icon, size: 22))),
        ),
      ),
    );
  }
}

class _SearchBox extends StatelessWidget {
  const _SearchBox({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    return Semantics(
      button: true,
      label: 'بحث',
      child: Material(
        color: scheme.surfaceContainer,
        shape: StadiumBorder(side: BorderSide(color: palette.border)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: SizedBox(
            height: 48,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  NoorIcon(NoorIcons.search, size: 20, color: palette.muted, fillOpacity: 0.25),
                  const SizedBox(width: 10),
                  Text('ابحث عن درس أو موضوع…', style: TextStyle(fontSize: 15, color: palette.muted)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The last opened lesson, or an invitation to start.
class _ContinueCard extends ConsumerWidget {
  const _ContinueCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    final progress = ref.watch(progressProvider);
    final subjectId = progress.lastSubjectId;
    final LessonRef? last = subjectId == null
        ? null
        : ref.watch(subjectProvider(subjectId)).when(
              data: (s) => s?.refOf(progress.lastLessonId ?? ''),
              loading: () => null,
              error: (e, st) => null,
            );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: palette.border),
    );

    if (last == null) {
      return Material(
        color: scheme.surfaceContainer,
        shape: shape,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('لسا ما بلّشت بأي درس', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(
                'أول ما تفتح درس، رح يطلع هون لتكمّل من وين وقفت.',
                style: TextStyle(fontSize: 14, height: 1.6, color: palette.muted),
              ),
            ],
          ),
        ),
      );
    }

    final done = progress.isDone(last.lesson.id);
    return Material(
      color: scheme.surfaceContainer,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/lesson/${last.subject.id}/${last.lesson.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 120,
              color: const Color(0xFF151C26),
              alignment: Alignment.center,
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: scheme.primary, shape: BoxShape.circle),
                child: Icon(Icons.play_arrow_rounded, size: 30, color: scheme.onPrimary, textDirection: TextDirection.ltr),
              ),
            ),
            NoorProgressBar(value: progress.ratioFor(last.subject), height: 3),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${last.subject.title} · ${last.unit.title}',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: palette.accentText),
                  ),
                  const SizedBox(height: 4),
                  Text(last.lesson.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(
                    done ? 'خلّصته · افتح الدرس التالي من صفحة المادة' : '${last.lesson.minutes} دقيقة · كمّل الدرس',
                    style: TextStyle(fontSize: 13, color: palette.muted),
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
