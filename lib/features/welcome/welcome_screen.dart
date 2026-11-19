import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/flavor.dart';
import '../../app/theme.dart';
import '../../app/theme_mode.dart';
import '../../widgets/brand_mark.dart';

/// First screen for a signed-out student (approved design, guide v1.1).
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  static const createAccount = 'إنشاء حساب';
  static const signIn = 'تسجيل الدخول';

  static const _features = [
    'شرح كامل للمنهاج العلمي، بكل المواد',
    'اختبارات ونماذج امتحانية مع تصحيح فوري',
    'مدرّس ذكي بيجاوبك بصوت أستاذك',
  ];

  void _comingSoon(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final palette = NoorPalette.of(context);
    final brightness = theme.brightness;
    final isDark = brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                // Fills the screen when there is room (buttons sit at the
                // bottom), scrolls when there isn't; capped width on desktop.
                constraints: BoxConstraints(maxWidth: 440, minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const BrandMark(size: 38),
                              const Spacer(),
                              IconButton(
                                tooltip: isDark ? 'الوضع النهاري' : 'الوضع الليلي',
                                icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
                                color: palette.muted,
                                onPressed: () => ref.read(themeModeProvider.notifier).toggle(brightness),
                              ),
                            ],
                          ),
                          const SizedBox(height: 56),
                          Text.rich(
                            TextSpan(
                              text: 'أستاذك معك،\n',
                              children: [
                                TextSpan(text: 'بأي ساعة.', style: TextStyle(color: palette.accentText)),
                              ],
                            ),
                            style: theme.textTheme.displaySmall?.copyWith(
                              fontSize: 40,
                              height: 1.3,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'منصة البكالوريا العلمي: دروس مسجّلة من أساتذتك، واختبارات، ومتابعة لتقدّمك.',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontSize: 17,
                              height: 1.7,
                              color: palette.muted,
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 32),
                            child: Divider(),
                          ),
                          for (final feature in _features)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 18),
                              child: Row(
                                children: [
                                  Container(
                                    width: 26,
                                    height: 26,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(color: NoorColors.amber, width: 1.5),
                                    ),
                                    child: Icon(Icons.check_rounded, size: 16, color: palette.accentText),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(feature, style: const TextStyle(fontSize: 16, height: 1.5)),
                                  ),
                                ],
                              ),
                            ),
                          const Spacer(),
                          const SizedBox(height: 24),
                          FilledButton(
                            onPressed: () => _comingSoon(context, 'قريباً: إنشاء الحساب برقم الموبايل'),
                            child: const Text(createAccount),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: () => _comingSoon(context, 'قريباً: تسجيل الدخول'),
                            child: const Text(signIn),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'نسخة تجريبية · ${AppFlavor.current.label}',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(color: palette.muted),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    );
  }
}
