import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/learning.dart';
import '../../app/theme.dart';
import '../../domain/content.dart';
import '../../widgets/action_card.dart';
import '../../widgets/noor_icon.dart';
import '../../widgets/progress.dart';
import '../../widgets/segmented.dart';

/// All subjects of the chosen track, with the student's progress in each.
class SubjectsTab extends ConsumerWidget {
  const SubjectsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tracks = ref.watch(tracksProvider);
    final trackId = ref.watch(selectedTrackProvider);
    final palette = NoorPalette.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        const Text('المواد', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        tracks.when(
          loading: () => const AsyncStateView(),
          error: (e, _) => AsyncStateView(error: e),
          data: (list) {
            if (list.isEmpty) return const SizedBox.shrink();
            final found = list.indexWhere((t) => t.id == trackId);
            final index = found < 0 ? 0 : found;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NoorSegmented(
                  items: [for (final t in list) SegmentItem(t.title)],
                  index: index,
                  onChanged: (i) => ref.read(selectedTrackProvider.notifier).select(list[i].id),
                ),
                const SizedBox(height: 10),
                Text(list[index].subtitle, style: TextStyle(fontSize: 13.5, color: palette.muted)),
              ],
            );
          },
        ),
        const SizedBox(height: 18),
        if (trackId == 'foundation') ...[
          ActionCard(
            icon: NoorIcons.target,
            title: 'ما بتعرف من وين تبلّش؟',
            subtitle: 'اختبار تحديد المستوى، ٨ أسئلة',
            highlight: true,
            onTap: () => context.push('/placement'),
          ),
          const SizedBox(height: 14),
        ],
        ref.watch(subjectsProvider(trackId)).when(
              loading: () => const AsyncStateView(),
              error: (e, _) => AsyncStateView(error: e),
              data: (subjects) => Column(
                children: [
                  for (final s in subjects)
                    Padding(padding: const EdgeInsets.only(bottom: 12), child: SubjectCard(subject: s)),
                ],
              ),
            ),
      ],
    );
  }
}

class SubjectCard extends ConsumerWidget {
  const SubjectCard({super.key, required this.subject});

  final Subject subject;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    final ratio = ref.watch(progressProvider).ratioFor(subject);

    return Material(
      color: scheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: palette.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => context.push('/subject/${subject.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      subject.glyph,
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: palette.accentText),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(subject.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 3),
                        Text(
                          '${subject.teacherName} · ${subject.lessonCount} درس',
                          style: TextStyle(fontSize: 13, color: palette.muted),
                        ),
                      ],
                    ),
                  ),
                  NoorIcon(NoorIcons.forward, size: 18, color: palette.muted),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: NoorProgressBar(value: ratio)),
                  const SizedBox(width: 10),
                  Text(
                    '${(ratio * 100).round()}٪',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: palette.muted),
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
