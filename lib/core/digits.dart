import 'package:flutter/services.dart';

const _arabicIndic = '٠١٢٣٤٥٦٧٨٩';
const _easternArabicIndic = '۰۱۲۳۴۵۶۷۸۹';

/// Turns Arabic-Indic digits (٠-٩, ۰-۹) into ASCII 0-9, leaving the rest as is.
String normalizeDigits(String input) {
  final out = StringBuffer();
  for (final ch in input.split('')) {
    final a = _arabicIndic.indexOf(ch);
    final e = _easternArabicIndic.indexOf(ch);
    if (a >= 0) {
      out.write(a);
    } else if (e >= 0) {
      out.write(e);
    } else {
      out.write(ch);
    }
  }
  return out.toString();
}

/// Keeps only digits, accepting Arabic-Indic digits from Arabic keyboards.
class DigitsOnlyFormatter extends TextInputFormatter {
  const DigitsOnlyFormatter({this.maxLength});

  final int? maxLength;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = normalizeDigits(newValue.text).replaceAll(RegExp(r'[^0-9]'), '');
    if (maxLength != null && digits.length > maxLength!) {
      digits = digits.substring(0, maxLength);
    }
    return TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
  }
}

/// 0-9 → ٠-٩ for numbers shown in Arabic text.
String arabicDigits(String input) =>
    input.replaceAllMapped(RegExp('[0-9]'), (m) => _arabicIndic[int.parse(m[0]!)]);
