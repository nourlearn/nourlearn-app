import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../widgets/noor_icon.dart';

/// The first tab. Real lessons, progress and the exam countdown fill in as
/// the content and the backend arrive; until then each card says what's next.
class HomeTab extends ConsumerWidget {
  const HomeTab({super.key, required this.onOpenTab});

  /// Switches the bottom bar tab (1 subjects, 3 tutor…).
  final ValueChanged<int> onOpenTab;

  static const subjects = [
    ('الرياضيات', 'ر'),
    ('الفيزياء', 'ف'),
    ('الكيمياء', 'ك'),
    ('علم الأحياء', 'ع'),
    ('اللغة العربية', 'ض'),
    ('اللغة الإنكليزية', 'E'),
  ];

  static String greeting(DateTime now) => now.hour < 12 ? 'صباح الخير' : 'مسا الخير';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(sessionProvider).profile;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = NoorPalette.of(context);
    final firstName = profile?.firstName ?? '';

    BoxDecoration card({Color? color}) => BoxDecoration(
          color: color ?? scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: palette.border),
        );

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
            _SquareButton(icon: NoorIcons.bell, label: 'الإشعارات', onTap: () => _soon(context)),
          ],
        ),
        const SizedBox(height: 18),
        _SearchBox(onTap: () => _soon(context)),
        const SizedBox(height: 22),
        Text('تابع التعلّم', style: theme.textTheme.titleMedium?.copyWith(fontSize: 17)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: card(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    alignment: Alignment.center,
                    child: const NoorIcon(NoorIcons.books, size: 24),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'لسا ما بلّشت بأي درس',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'أول ما تفتح درس، رح يطلع هون لتكمّل من وين وقفت.',
                style: TextStyle(fontSize: 14, height: 1.6, color: palette.muted),
              ),
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: () => onOpenTab(1),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                child: const Text('تصفّح المواد', style: TextStyle(fontSize: 15)),
              ),
            ],
          ),
        ),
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
        Material(
          color: scheme.surfaceContainer,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: palette.border),
          ),
          child: Column(
            children: [
              for (var i = 0; i < subjects.length; i++) ...[
                if (i > 0) Divider(indent: 16, endIndent: 16, color: palette.border),
                ListTile(
                  onTap: () => onOpenTab(1),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      subjects[i].$2,
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: palette.accentText),
                    ),
                  ),
                  title: Text(subjects[i].$1, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  subtitle: Text('الدروس نازلة قريباً', style: TextStyle(fontSize: 13, color: palette.muted)),
                  trailing: NoorIcon(NoorIcons.forward, size: 18, color: palette.muted),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  static void _soon(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('قريباً')));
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
