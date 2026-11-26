import '../../domain/devices.dart';

/// Where the slots live (guide v1.11): Firestore in real builds
/// (users/{uid}/devices/{kind}), memory in demo builds and tests.
abstract interface class DeviceRegistry {
  /// Takes the slot when it is free, refreshes «last seen» when it is ours.
  Future<DeviceCheck> claim({
    required String userId,
    required DeviceKind kind,
    required String deviceId,
    required String name,
  });

  /// A student's bound devices (the student or the administration).
  Future<List<BoundDevice>> list(String userId);

  /// Frees both slots (administration only).
  Future<void> reset(String userId);
}

class InMemoryDeviceRegistry implements DeviceRegistry {
  final _slots = <String, Map<DeviceKind, BoundDevice>>{};

  @override
  Future<DeviceCheck> claim({
    required String userId,
    required DeviceKind kind,
    required String deviceId,
    required String name,
  }) async {
    final mine = _slots.putIfAbsent(userId, () => {});
    final decided = decideSlot(mine[kind], deviceId);
    if (decided == DeviceCheck.blocked) return DeviceCheck.blocked;
    final now = DateTime.now();
    mine[kind] = BoundDevice(
      kind: kind,
      deviceId: deviceId,
      name: name,
      boundAt: mine[kind]?.boundAt ?? now,
      lastSeen: now,
    );
    return DeviceCheck.ok;
  }

  @override
  Future<List<BoundDevice>> list(String userId) async => [...?_slots[userId]?.values];

  @override
  Future<void> reset(String userId) async => _slots.remove(userId);
}
