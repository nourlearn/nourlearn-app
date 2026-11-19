import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/app/router.dart';
import 'package:nourlearn/app/session.dart';
import 'package:nourlearn/core/digits.dart';
import 'package:nourlearn/core/syrian_phone.dart';
import 'package:nourlearn/domain/app_user.dart';
import 'package:nourlearn/domain/student_profile.dart';

void main() {
  group('normalizeDigits', () {
    test('turns Arabic-Indic digits into ASCII', () {
      expect(normalizeDigits('٠٩٤٤١٢٣٤٥٦'), '0944123456');
      expect(normalizeDigits('۰۹۴۴'), '0944');
      expect(normalizeDigits('09 44'), '09 44');
    });
  });

  group('SyrianPhone', () {
    test('accepts the usual ways of writing a mobile number', () {
      for (final input in ['0944123456', '944123456', '+963944123456', '00963944123456', '٠٩٤٤١٢٣٤٥٦', '094 412 3456']) {
        expect(SyrianPhone.validate(input), isNull, reason: input);
        expect(SyrianPhone.toE164(input), '+963944123456', reason: input);
      }
    });

    test('explains what is wrong', () {
      expect(SyrianPhone.validate(''), 'اكتب رقم الموبايل');
      expect(SyrianPhone.validate('0114567890'), contains('09'));
      expect(SyrianPhone.validate('094412'), contains('١٠ أرقام'));
      expect(SyrianPhone.validate('09441234567'), isNotNull);
    });

    test('displays numbers grouped', () {
      expect(SyrianPhone.display('+963944123456'), '+963 944 123 456');
    });
  });

  group('StudentProfile', () {
    test('needs a three-part name', () {
      expect(StudentProfile.validateFullName(''), isNotNull);
      expect(StudentProfile.validateFullName('أحمد محمد'), isNotNull);
      expect(StudentProfile.validateFullName('  أحمد   محمد  الخطيب '), isNull);
    });
  });

  group('guard', () {
    const user = AppUser(id: 'u1', phone: '+963944123456');
    const profile = StudentProfile(
      fullName: 'أحمد محمد الخطيب',
      phone: '+963944123456',
      governorate: 'دمشق',
      parentPhone: '+963933111222',
      targetSpecialization: 'الطب البشري',
    );

    test('signed out: only welcome and sign-in', () {
      const s = Session();
      expect(guard(s, Routes.welcome), isNull);
      expect(guard(s, Routes.phone), isNull);
      expect(guard(s, Routes.home), Routes.welcome);
      expect(guard(s, Routes.profile), Routes.welcome);
    });

    test('signed in without details: the profile step', () {
      const s = Session(user: user);
      expect(guard(s, Routes.home), Routes.profile);
      expect(guard(s, Routes.code), Routes.profile);
      expect(guard(s, Routes.profile), isNull);
    });

    test('complete: the app', () {
      const s = Session(user: user, profile: profile);
      expect(guard(s, Routes.home), isNull);
      expect(guard(s, Routes.welcome), Routes.home);
      expect(guard(s, Routes.profile), Routes.home);
    });
  });
}
