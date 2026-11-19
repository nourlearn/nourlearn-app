import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/learning.dart';
import '../../app/theme.dart';
import '../../widgets/noor_icon.dart';

/// Shown when a student taps a lesson that needs a subscription.
Future<void> showLockedSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
    builder: (context) {
      final scheme = Theme.of(context).colorScheme;
      final palette = NoorPalette.of(context);
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(color: scheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(20)),
                  alignment: Alignment.center,
                  child: NoorIcon(NoorIcons.lock, size: 32, color: palette.accentText),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'هالدرس للمشتركين',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                'اشترك لتفتح كل الدروس والملفات والاختبارات. أول درس بكل مادة مجاني لتجرّب.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, height: 1.7, color: palette.muted),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('صفحة الاشتراك نازلة بالجزء الجاي')),
                  );
                },
                child: const Text('اشترك'),
              ),
              if (ref.read(contentRepositoryProvider).isDemo) ...[
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () {
                    ref.read(subscriptionAccessProvider.notifier).set(true);
                    Navigator.of(context).pop();
                  },
                  child: const Text('تجربة: افتح كل الدروس'),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}
