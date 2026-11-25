import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/app/router.dart';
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
}
