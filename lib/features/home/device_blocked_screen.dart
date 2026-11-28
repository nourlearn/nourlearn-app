import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/device_state.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../domain/devices.dart';
import '../../widgets/brand_mark.dart';

/// The two-device rule (guide v1.11): this device's slot belongs to another
/// device of the same kind.
class DeviceBlockedScreen extends ConsumerWidget {
  const DeviceBlockedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    final kind = thisDeviceKind();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(24),
              children: [
                const Center(child: NoorLogo(size: 64)),
                const SizedBox(height: 22),
                const Text(
                  'حسابك مربوط بجهاز آخر',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Text(
                  'يعمل كل حساب على ${DeviceKind.mobile.label} واحد و${DeviceKind.computer.label} واحد فقط. '
                  'خانة الـ${kind.label} في حسابك محجوزة لجهاز آخر.\n'
                  'إذا غيّرت جهازك أو حذفت بيانات التطبيق، أرسل إلينا طلب نقل وسنحرّر لك الخانة.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14.5, height: 1.7, color: palette.muted),
                ),
                const SizedBox(height: 22),
                FilledButton(
                  onPressed: () => context.push('/support?kind=device'),
                  child: const Text('طلب نقل الجهاز'),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => ref.read(deviceGateProvider.notifier).retry(),
                  child: const Text('أعد المحاولة'),
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: () => ref.read(sessionProvider.notifier).signOut(),
                  child: const Text('تسجيل الخروج'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
