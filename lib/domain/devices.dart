/// The two-device rule (guide v1.11): every student has one mobile slot and
/// one computer slot.
enum DeviceKind {
  mobile('موبايل'),
  computer('كمبيوتر');

  const DeviceKind(this.label);
  final String label;
}

/// A device bound to a slot.
class BoundDevice {
  const BoundDevice({
    required this.kind,
    required this.deviceId,
    required this.name,
    required this.boundAt,
    this.lastSeen,
  });

  final DeviceKind kind;

  /// A random id made once on the device and kept there.
  final String deviceId;

  /// What the student sees: «موبايل أندرويد», «كمبيوتر ويندوز»…
  final String name;
  final DateTime boundAt;
  final DateTime? lastSeen;
}

/// What happened when this device asked for its slot.
enum DeviceCheck {
  /// The slot was free and is now ours, or it was already ours.
  ok,

  /// Another device holds this slot.
  blocked,
}

/// Decides what the app does with a slot it just read (pure, tested).
/// `null` = the slot is free: claim it.
DeviceCheck? decideSlot(BoundDevice? current, String myDeviceId) {
  if (current == null) return null;
  return current.deviceId == myDeviceId ? DeviceCheck.ok : DeviceCheck.blocked;
}
