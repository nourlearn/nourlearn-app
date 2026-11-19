import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/flavor.dart';
import '../../app/theme_mode.dart';
import '../../widgets/lantern.dart';

/// First screen of the app. For now it only shows the brand, so every build
/// (Android, Windows, Web) can be checked end to end.
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  static const appName = 'منصة نور التعليمية';
  static const slogan = '«أستاذك معك، بأي ساعة»';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final brightness = theme.brightness;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Lantern(size: 150),
                      const SizedBox(height: 24),
                      Text(
                        appName,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        slogan,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                        ),
                      ),
                      const SizedBox(height: 40),
                      FilledButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              const SnackBar(content: Text('قريباً: تسجيل الدخول وبداية الدراسة')),
                            );
                        },
                        child: const Text('يلا نبلّش'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              bottom: 12,
              start: 0,
              end: 0,
              child: Text(
                'نسخة تجريبية · ${AppFlavor.current.label}',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                ),
              ),
            ),
            // Last child so it sits on top of the scrollable content and receives taps.
            PositionedDirectional(
              top: 8,
              end: 8,
              child: IconButton(
                tooltip: brightness == Brightness.dark ? 'الوضع النهاري' : 'الوضع الليلي',
                icon: Icon(
                  brightness == Brightness.dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                ),
                onPressed: () => ref.read(themeModeProvider.notifier).toggle(brightness),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
