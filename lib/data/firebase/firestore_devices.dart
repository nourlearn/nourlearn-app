import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/devices.dart';
import '../devices/device_registry.dart';

/// users/{uid}/devices/{mobile|computer} (guide v1.11). firestore.rules let
/// the student create a free slot and refresh lastSeen on their own slot,
/// nothing else; only the administration deletes.
class FirestoreDeviceRegistry implements DeviceRegistry {
  FirestoreDeviceRegistry({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _slots(String uid) => _db.collection('users').doc(uid).collection('devices');

  static BoundDevice? _read(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    if (d == null) return null;
    DateTime? time(Object? v) => v is Timestamp ? v.toDate() : null;
    return BoundDevice(
      kind: doc.id == DeviceKind.computer.name ? DeviceKind.computer : DeviceKind.mobile,
      deviceId: (d['deviceId'] as String?) ?? '',
      name: (d['name'] as String?) ?? '',
      boundAt: time(d['boundAt']) ?? DateTime.now(),
      lastSeen: time(d['lastSeen']),
    );
  }

  @override
  Future<DeviceCheck> claim({
    required String userId,
    required DeviceKind kind,
    required String deviceId,
    required String name,
  }) async {
    final ref = _slots(userId).doc(kind.name);
    final decided = decideSlot(_read(await ref.get()), deviceId);
    if (decided == DeviceCheck.blocked) return DeviceCheck.blocked;
    if (decided == null) {
      try {
        await ref.set({
          'deviceId': deviceId,
          'name': name,
          'boundAt': FieldValue.serverTimestamp(),
          'lastSeen': FieldValue.serverTimestamp(),
        });
        return DeviceCheck.ok;
      } on FirebaseException {
        // Someone else took the slot a moment ago: read it again.
        return decideSlot(_read(await ref.get()), deviceId) ?? DeviceCheck.blocked;
      }
    }
    try {
      await ref.update({'lastSeen': FieldValue.serverTimestamp()});
    } catch (_) {
      // «Last seen» is a nicety; the slot is ours either way.
    }
    return DeviceCheck.ok;
  }

  @override
  Future<List<BoundDevice>> list(String userId) async {
    final snap = await _slots(userId).get();
    return snap.docs.map(_read).whereType<BoundDevice>().toList();
  }

  @override
  Future<void> reset(String userId) async {
    final snap = await _slots(userId).get();
    final batch = _db.batch();
    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}
