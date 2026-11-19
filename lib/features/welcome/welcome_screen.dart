import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/flavor.dart';
import '../../app/router.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../app/theme_mode.dart';
import '../../data/auth/auth_repository.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/form_page.dart';
import '../../widgets/noor_icon.dart';

/// First screen for a signed-out student (guide v1.3: Google first, phone second).
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  static const google = 'المتابعة بحساب Google';
  static const phone = 'الدخول برقم الموبايل';

  static const _features = [
    'شرح كامل للمنهاج العلمي، بكل المواد',
    'اختبارات ونماذج امتحانية مع تصحيح فوري',
    'مدرّس ذكي بيجاوبك بأسلوب أستاذك',
  ];

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  bool _loading = false;

  Future<void> _google() async {
    setState(() => _loading = true);
    try {
      await ref.read(sessionProvider.notifier).signInWithGoogle();
    } on AuthException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack('ما قدرنا نفوت بحساب Google. تأكّد من النت وجرّب مرة تانية');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = NoorPalette.of(context);
    final brightness = theme.brightness;
    final isDark = brightness == Brightness.dark;
    final isDemo = ref.watch(authRepositoryProvider).isDemo;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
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
                              tooltip: isDark ? 'الوضع الفاتح' : 'الوضع الرمادي',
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
                          style: TextStyle(fontSize: 17, height: 1.7, color: palette.muted),
                        ),
                        const Padding(padding: EdgeInsets.symmetric(vertical: 32), child: Divider()),
                        for (final feature in WelcomeScreen._features)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 18),
                            child: Row(
                              children: [
                                NoorIcon(NoorIcons.check, size: 24, color: palette.accentText, fillOpacity: 0.25),
                                const SizedBox(width: 12),
                                Expanded(child: Text(feature, style: const TextStyle(fontSize: 16, height: 1.5))),
                              ],
                            ),
                          ),
                        const Spacer(),
                        const SizedBox(height: 24),
                        LoadingButton(label: WelcomeScreen.google, loading: _loading, onPressed: _google),
                        if (isDemo) ...[
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: _loading ? null : () => context.push(Routes.phone),
                            child: const Text(WelcomeScreen.phone),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Text(
                          isDemo
                              ? 'نسخة تجريبية · ${AppFlavor.current.label} · الدخول تجريبي، والمعلومات بتنمسح عند الإغلاق'
                              : 'نسخة ${AppFlavor.current.label} · قيد التجهيز',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(color: palette.muted, height: 1.5),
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
