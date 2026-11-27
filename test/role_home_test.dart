import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/app/router.dart';
import 'package:nourlearn/app/session.dart';
import 'package:nourlearn/domain/app_user.dart';
import 'package:nourlearn/domain/student_profile.dart';
import 'package:nourlearn/domain/studio.dart';

void main() {
  test('each role lands in its own app', () {
    expect(roleHome(UserRole.admin, true, '/'), '/admin');
    expect(roleHome(UserRole.teacher, true, '/'), '/studio');
    expect(roleHome(UserRole.director, true, '/'), '/director');
    expect(roleHome(UserRole.student, true, '/'), isNull);
  });

  test('a short wait until the role is known, then straight home', () {
    expect(roleHome(UserRole.student, false, '/'), Routes.loading);
    expect(roleHome(UserRole.student, false, Routes.loading), isNull);
    expect(roleHome(UserRole.admin, true, Routes.loading), '/admin');
    expect(roleHome(UserRole.student, true, Routes.loading), '/');
  });

  test('team members can still open other screens they need', () {
    expect(roleHome(UserRole.admin, true, '/settings'), isNull);
    expect(roleHome(UserRole.teacher, true, '/studio/brain'), isNull);
  });

  group('team members never get the student details step (guide v1.10)', () {
    const admin = AppUser(id: 'a1', email: 'admin@example.com', displayName: 'نور');
    const noDetails = Session(user: admin);
    const profile = StudentProfile(
      fullName: 'أحمد محمد الخطيب',
      phone: '+963944123456',
      governorate: 'دمشق',
      parentPhone: '+963933111222',
      targetSpecialization: 'الطب البشري',
    );

    test('signed in: wait for the role before anything else', () {
      expect(appRedirect(noDetails, UserRole.student, false, Routes.profile), Routes.loading);
      expect(appRedirect(noDetails, UserRole.student, false, Routes.loading), isNull);
    });

    test('the admin goes straight to the dashboard, never the profile step', () {
      expect(appRedirect(noDetails, UserRole.admin, true, Routes.loading), '/admin');
      expect(appRedirect(noDetails, UserRole.admin, true, Routes.profile), '/admin');
      expect(appRedirect(noDetails, UserRole.admin, true, Routes.welcome), '/admin');
      expect(appRedirect(noDetails, UserRole.admin, true, '/admin'), isNull);
      expect(appRedirect(noDetails, UserRole.admin, true, '/settings'), isNull);
    });

    test('teachers and the institute director too', () {
      expect(appRedirect(noDetails, UserRole.teacher, true, Routes.loading), '/studio');
      expect(appRedirect(noDetails, UserRole.teacher, true, Routes.profile), '/studio');
      expect(appRedirect(noDetails, UserRole.teacher, true, '/admin'), '/');
      expect(appRedirect(noDetails, UserRole.director, true, Routes.loading), '/director');
    });

    test('students still fill their details first, then the student app', () {
      expect(appRedirect(noDetails, UserRole.student, true, Routes.loading), Routes.profile);
      expect(appRedirect(noDetails, UserRole.student, true, Routes.profile), isNull);
      const done = Session(user: admin, profile: profile);
      expect(appRedirect(done, UserRole.student, true, Routes.loading), Routes.home);
      expect(appRedirect(done, UserRole.student, true, Routes.home), isNull);
      expect(appRedirect(done, UserRole.student, true, '/admin'), Routes.home);
    });

    test('signed out: welcome and sign-in only', () {
      expect(appRedirect(const Session(), UserRole.student, false, Routes.home), Routes.welcome);
      expect(appRedirect(const Session(), UserRole.student, false, Routes.welcome), isNull);
    });
  });

  test('the employee lands on the dashboard and stays in it (guide v1.13)', () {
    expect(roleHome(UserRole.employee, true, Routes.loading), '/admin');
    expect(roleGuard(UserRole.employee, '/admin'), isNull);
    expect(roleGuard(UserRole.employee, '/admin/announce'), Routes.home);
    expect(roleGuard(UserRole.employee, '/studio'), Routes.home);
    expect(roleGuard(UserRole.employee, '/director'), Routes.home);
    expect(roleGuard(UserRole.employee, '/settings'), isNull);
  });
}
