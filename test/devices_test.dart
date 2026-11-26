import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/app/device_state.dart';
import 'package:nourlearn/app/router.dart';
import 'package:nourlearn/app/session.dart';
import 'package:nourlearn/data/devices/device_registry.dart';
import 'package:nourlearn/domain/app_user.dart';
import 'package:nourlearn/domain/devices.dart';
import 'package:nourlearn/domain/student_profile.dart';
import 'package:nourlearn/domain/studio.dart';

void main() {
  group('two devices per student (guide v1.11)', () {
    test('a free slot is claimed, the same device passes, another is blocked', () async {
      final r = InMemoryDeviceRegistry();
      Future<DeviceCheck> claim(DeviceKind k, String id) =>
          r.claim(userId: 'u1', kind: k, deviceId: id, name: 'جهاز');
      expect(await claim(DeviceKind.mobile, 'phone-a'), DeviceCheck.ok);
      expect(await claim(DeviceKind.mobile, 'phone-a'), DeviceCheck.ok);
      expect(await claim(DeviceKind.mobile, 'phone-b'), DeviceCheck.blocked);
      // The computer slot is separate.
      expect(await claim(DeviceKind.computer, 'pc-a'), DeviceCheck.ok);
      expect((await r.list('u1')).length, 2);
      // Another student is not affected.
      expect(await r.claim(userId: 'u2', kind: DeviceKind.mobile, deviceId: 'phone-b', name: 'x'), DeviceCheck.ok);
    });

    test('the administration frees both slots', () async {
      final r = InMemoryDeviceRegistry();
      await r.claim(userId: 'u1', kind: DeviceKind.mobile, deviceId: 'phone-a', name: 'x');
      await r.reset('u1');
      expect(await r.list('u1'), isEmpty);
      expect(await r.claim(userId: 'u1', kind: DeviceKind.mobile, deviceId: 'phone-b', name: 'x'), DeviceCheck.ok);
    });

    test('decideSlot', () {
      final bound = BoundDevice(kind: DeviceKind.mobile, deviceId: 'a', name: 'x', boundAt: DateTime(2026));
      expect(decideSlot(null, 'a'), isNull);
      expect(decideSlot(bound, 'a'), DeviceCheck.ok);
      expect(decideSlot(bound, 'b'), DeviceCheck.blocked);
    });

    test('device ids are random 32-character hex', () {
      final a = newDeviceId(), b = newDeviceId();
      expect(a, matches(RegExp(r'^[0-9a-f]{32}$')));
      expect(a, isNot(b));
    });

    test('routing: wait for the check, then home or the blocked screen', () {
      const user = AppUser(id: 's1', email: 's@example.com');
      const profile = StudentProfile(
        fullName: 'أحمد محمد الخطيب',
        phone: '+963944123456',
        governorate: 'دمشق',
        parentPhone: '+963933111222',
        targetSpecialization: 'الطب البشري',
      );
      const s = Session(user: user, profile: profile);
      expect(appRedirect(s, UserRole.student, true, Routes.loading, device: null), isNull);
      expect(appRedirect(s, UserRole.student, true, Routes.home, device: null), Routes.loading);
      expect(appRedirect(s, UserRole.student, true, Routes.home, device: DeviceCheck.blocked), Routes.device);
      expect(appRedirect(s, UserRole.student, true, Routes.device, device: DeviceCheck.blocked), isNull);
      expect(appRedirect(s, UserRole.student, true, '/support?kind=device', device: DeviceCheck.blocked), isNull);
      expect(appRedirect(s, UserRole.student, true, Routes.loading, device: DeviceCheck.ok), Routes.home);
      expect(appRedirect(s, UserRole.student, true, Routes.device, device: DeviceCheck.ok), Routes.home);
      // Team members are never checked.
      expect(appRedirect(s, UserRole.admin, true, Routes.loading, device: null), '/admin');
    });
  });
}
