import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/devices/device_registry.dart';
import '../domain/app_user.dart';
import '../domain/devices.dart';
import '../domain/studio.dart';
import '../domain/video.dart';
import 'session.dart';
import 'studio_state.dart';

/// Which slot this device takes (guide v1.11). A browser on a phone counts
/// as the mobile.
DeviceKind thisDeviceKind() {
  final phoneOs = defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;
  return phoneOs ? DeviceKind.mobile : DeviceKind.computer;
}

/// What the student sees for this device.
String thisDeviceName() {
  if (kIsWeb) return thisDeviceKind() == DeviceKind.mobile ? 'متصفح موبايل' : 'متصفح كمبيوتر';
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => 'موبايل أندرويد',
    TargetPlatform.iOS => 'آيفون',
    TargetPlatform.windows => 'كمبيوتر ويندوز',
    TargetPlatform.macOS => 'ماك',
    _ => 'كمبيوتر',
  };
}

/// The random id kept on this device. Clearing the app's data (or the
/// browser's) makes a new one, which counts as a new device.
abstract interface class DeviceIdStore {
  Future<String> id();
}

class PrefsDeviceIdStore implements DeviceIdStore {
  static const _key = 'noon.deviceId';

  @override
  Future<String> id() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    if (saved != null && saved.isNotEmpty) return saved;
    final fresh = newDeviceId();
    await prefs.setString(_key, fresh);
    return fresh;
  }
}

/// Demo builds and tests: one fixed id.
class FixedDeviceIdStore implements DeviceIdStore {
  const FixedDeviceIdStore([this.value = 'this-device']);

  final String value;

  @override
  Future<String> id() async => value;
}

/// 128 random bits as hex.
String newDeviceId() {
  final r = Random.secure();
  return List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
}

final deviceRegistryProvider = Provider<DeviceRegistry>((ref) => InMemoryDeviceRegistry());
final deviceIdStoreProvider = Provider<DeviceIdStore>((ref) => const FixedDeviceIdStore());

/// The two-device check for the signed-in student (guide v1.11). Null while
/// it is running; team members are always [DeviceCheck.ok]. A network error
/// lets the student in: the server checks the device again before any video.
class DeviceGate extends Notifier<DeviceCheck?> {
  @override
  DeviceCheck? build() {
    final user = ref.watch(sessionProvider.select((s) => s.user));
    final role = ref.watch(roleProvider);
    final ready = ref.watch(roleReadyProvider);
    if (user == null || !ready) return null;
    if (role != UserRole.student) return DeviceCheck.ok;
    _check(user);
    return null;
  }

  Future<void> _check(AppUser user) async {
    try {
      final id = await ref.read(deviceIdStoreProvider).id();
      final result = await ref.read(deviceRegistryProvider).claim(
            userId: user.id,
            kind: thisDeviceKind(),
            deviceId: id,
            name: thisDeviceName(),
          );
      if (ref.mounted) state = result;
    } catch (_) {
      if (ref.mounted) state = DeviceCheck.ok;
    }
  }

  /// Ask again (after the administration freed the slot).
  void retry() {
    final user = ref.read(sessionProvider).user;
    if (user == null) return;
    state = null;
    _check(user);
  }
}

final deviceGateProvider = NotifierProvider<DeviceGate, DeviceCheck?>(DeviceGate.new);

/// A student's bound devices, for «أجهزتي» and the admin dashboard.
final devicesOfProvider = FutureProvider.family<List<BoundDevice>, String>(
  (ref, userId) => ref.watch(deviceRegistryProvider).list(userId),
);

/// Lesson videos (guide v1.11): pending until the signing server is live.
final videoGateProvider = Provider<VideoGate>((ref) => const PendingVideoGate());
