import 'digits.dart';

/// Syrian mobile numbers: 09XXXXXXXX locally, +9639XXXXXXXX internationally.
abstract final class SyrianPhone {
  static const countryCode = '+963';

  /// The 9 national digits (9XXXXXXXX), or null when the input is not a mobile number.
  static String? nationalDigits(String input) {
    var d = normalizeDigits(input).replaceAll(RegExp(r'[^0-9]'), '');
    if (d.startsWith('00963')) d = d.substring(5);
    if (d.startsWith('963')) d = d.substring(3);
    if (d.startsWith('0')) d = d.substring(1);
    if (d.length != 9 || !d.startsWith('9')) return null;
    return d;
  }

  /// An Arabic error message for the student, or null when the number is valid.
  static String? validate(String input) {
    final d = normalizeDigits(input).replaceAll(RegExp(r'[^0-9]'), '');
    if (d.isEmpty) return 'اكتب رقم الهاتف';
    if (nationalDigits(input) != null) return null;
    final local = d.startsWith('0') ? d.substring(1) : d;
    if (local.isNotEmpty && !local.startsWith('9')) return 'يجب أن يبدأ رقم الهاتف بـ 09';
    return 'يجب أن يتكون الرقم من ١٠ أرقام، مثل 0944123456';
  }

  /// +9639XXXXXXXX. Call only after [validate] returned null.
  static String toE164(String input) => '$countryCode${nationalDigits(input)!}';

  /// "+963 944 123 456" for display (always left to right).
  static String display(String e164) {
    final d = nationalDigits(e164);
    if (d == null) return e164;
    return '$countryCode ${d.substring(0, 3)} ${d.substring(3, 6)} ${d.substring(6)}';
  }
}
