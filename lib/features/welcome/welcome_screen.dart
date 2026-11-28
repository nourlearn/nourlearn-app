import 'dart:math' as math;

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
import '../../widgets/motion.dart';

/// First screen for a signed-out student (guide v1.3: Google first, phone second).
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  static const google = 'المتابعة بحساب Google';
  static const phone = 'الدخول برقم الهاتف';

  static const _features = [
    'شرح كامل للمنهاج العلمي، بكل المواد',
    'اختبارات ونماذج امتحانية مع تصحيح فوري',
    'مدرّس ذكي يجيبك بأسلوب أستاذك',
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
      _snack('تعذّر الدخول بحساب Google. تأكّد من الاتصال بالإنترنت وحاول مرة أخرى');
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
    final brightness = theme.brightness;
    final isDark = brightness == Brightness.dark;
    final isDemo = ref.watch(authRepositoryProvider).isDemo;
    const onBlue = Colors.white;
    final soft = Colors.white.withValues(alpha: 0.82);

    final panel = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const FadeSlideIn(child: BrandMark(size: 38, color: onBlue)),
            const Spacer(),
            IconButton(
              tooltip: isDark ? 'الوضع الفاتح' : 'الوضع الليلي',
              icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
              color: soft,
              onPressed: () => ref.read(themeModeProvider.notifier).toggle(brightness),
            ),
          ],
        ),
        const SizedBox(height: 44),
        FadeSlideIn(
          delay: const Duration(milliseconds: 150),
          child: Text.rich(
            const TextSpan(
              text: 'أستاذك معك،\n',
              children: [TextSpan(text: 'في أي ساعة.', style: TextStyle(color: NoorColors.sun))],
            ),
            style: theme.textTheme.displaySmall?.copyWith(fontSize: 42, height: 1.3, fontWeight: FontWeight.w700, color: onBlue),
          ),
        ),
        const SizedBox(height: 14),
        FadeSlideIn(
          delay: const Duration(milliseconds: 300),
          child: Text(
            'منصة البكالوريا العلمي: دروس مسجّلة من أساتذتك، واختبارات، ومتابعة لتقدّمك.',
            style: TextStyle(fontSize: 17, height: 1.7, color: soft),
          ),
        ),
        const SizedBox(height: 28),
        for (var i = 0; i < WelcomeScreen._features.length; i++)
          FadeSlideIn(
            delay: Duration(milliseconds: 450 + i * 120),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(color: NoorColors.sun, shape: BoxShape.circle),
                    child: const Icon(Icons.check_rounded, size: 18, color: NoorColors.ink),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(WelcomeScreen._features[i], style: const TextStyle(fontSize: 15.5, height: 1.5, color: onBlue))),
                ],
              ),
            ),
          ),
        const Spacer(),
        const SizedBox(height: 24),
        FadeSlideIn(
          delay: const Duration(milliseconds: 850),
          child: Theme(
            data: theme.copyWith(
              filledButtonTheme: FilledButtonThemeData(
                style: theme.filledButtonTheme.style?.copyWith(
                  backgroundColor: const WidgetStatePropertyAll(Colors.white),
                  foregroundColor: const WidgetStatePropertyAll(NoorColors.blue),
                ),
              ),
            ),
            child: LoadingButton(label: WelcomeScreen.google, loading: _loading, onPressed: _google),
          ),
        ),
        if (isDemo) ...[
          const SizedBox(height: 12),
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: onBlue, side: BorderSide(color: Colors.white.withValues(alpha: 0.5), width: 1.5)),
            onPressed: _loading ? null : () => context.push(Routes.phone),
            child: const Text(WelcomeScreen.phone),
          ),
        ],
        const SizedBox(height: 16),
        Text(
          isDemo
              ? 'نسخة تجريبية · ${AppFlavor.current.label} · الدخول تجريبي، والمعلومات تُحذف عند الإغلاق'
              : 'نسخة ${AppFlavor.current.label}',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(color: soft, height: 1.5),
        ),
      ],
    );

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: NoorColors.splashGradient),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 900;
              final form = SingleChildScrollView(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 440, minHeight: constraints.maxHeight),
                    child: IntrinsicHeight(
                      child: Padding(padding: const EdgeInsets.fromLTRB(24, 16, 24, 20), child: panel),
                    ),
                  ),
                ),
              );
              if (!wide) return form;
              // Computer: the sign-in on one side, the app at work on the other.
              return Row(
                children: [
                  Expanded(flex: 5, child: form),
                  const Expanded(flex: 6, child: _WelcomeShowcase()),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Wide screens only: the logo glowing, surrounded by floating cards that
/// show what the app does.
class _WelcomeShowcase extends StatelessWidget {
  const _WelcomeShowcase();

  @override
  Widget build(BuildContext context) {
    Widget card(String title, String sub, IconData icon, Color color) => Container(
          width: 250,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 30, offset: const Offset(0, 14))],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
                child: Icon(icon, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: NoorColors.ink)),
                    Text(sub, style: const TextStyle(fontSize: 12.5, color: NoorColors.inkMuted)),
                  ],
                ),
              ),
            ],
          ),
        );
    return Center(
      child: SizedBox(
        width: 560,
        height: 560,
        child: Stack(
          alignment: Alignment.center,
          children: [
            const PulseRing(color: Colors.white, radius: 60, child: NoorLogo(size: 180, glow: true)),
            PositionedDirectional(
              top: 40,
              start: 0,
              child: FadeSlideIn(delay: const Duration(milliseconds: 500), child: _Bob(child: card('أكمل الدرس', 'الاشتقاق · ٦٠٪', Icons.play_arrow_rounded, NoorColors.blue))),
            ),
            PositionedDirectional(
              top: 210,
              end: 0,
              child: FadeSlideIn(delay: const Duration(milliseconds: 750), child: _Bob(phase: 1.2, child: card('أحسنت يا بطل!', '+٢٠ نقطة', Icons.check_rounded, NoorColors.mint))),
            ),
            PositionedDirectional(
              bottom: 40,
              start: 30,
              child: FadeSlideIn(delay: const Duration(milliseconds: 1000), child: _Bob(phase: 2.4, child: card('المدرس الذكي', 'يجيبك بصوت أستاذك', Icons.chat_bubble_outline_rounded, NoorColors.violet))),
            ),
          ],
        ),
      ),
    );
  }
}

/// Floats gently up and down.
class _Bob extends StatefulWidget {
  const _Bob({required this.child, this.phase = 0});

  final Widget child;
  final double phase;

  @override
  State<_Bob> createState() => _BobState();
}

class _BobState extends State<_Bob> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 6));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!reduceMotion(context) && !_c.isAnimating) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => Transform.translate(offset: Offset(0, 10 * math.sin(_c.value * math.pi * 2 + widget.phase)), child: child),
      child: widget.child,
    );
  }
}
