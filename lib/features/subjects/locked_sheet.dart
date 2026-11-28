import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/billing_state.dart';
import '../../app/theme.dart';
import '../../widgets/noor_icon.dart';

/// Shown when a student taps a lesson or quiz that needs a subscription.
Future<void> showLockedSheet(BuildContext context, WidgetRef ref, {String? subjectId}) {
  final router = GoRouter.of(context);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
    builder: (context) {
      final scheme = Theme.of(context).colorScheme;
      final palette = NoorPalette.of(context);
      final payments = ref.read(paymentsEnabledProvider);
      final pending = ref.read(billingProvider).value?.hasPending ?? false;
      void go(String location) {
        Navigator.of(context).pop();
        router.push(location);
      }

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
                'هذا الدرس للمشتركين',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                pending
                    ? 'وصل طلب اشتراكك وهو قيد المراجعة. يُفعَّل خلال ساعات ويصلك إشعار.'
                    : 'اشترك لتفتح كل الدروس والملفات والاختبارات. أول درس في كل مادة مجاني للتجربة.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, height: 1.7, color: palette.muted),
              ),
              const SizedBox(height: 20),
              if (pending)
                FilledButton(onPressed: () => go('/subscription'), child: const Text('حالة طلبي'))
              else if (payments)
                FilledButton(
                  onPressed: () => go(subjectId == null ? '/plans' : '/plans?subject=$subjectId'),
                  child: const Text('اشترك'),
                )
              else
                Text(
                  'الاشتراك من موقع المنصة أو من المعهد.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: palette.muted),
                ),
              const SizedBox(height: 10),
              OutlinedButton(onPressed: () => go('/activate'), child: const Text('لدي كود من المعهد')),
              if (ref.read(billingRepositoryProvider).isDemo) ...[
                const SizedBox(height: 4),
                TextButton(
                  onPressed: () {
                    ref.read(demoUnlockProvider.notifier).set(true);
                    Navigator.of(context).pop();
                  },
                  child: const Text('تجربة: فتح كل الدروس'),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}
