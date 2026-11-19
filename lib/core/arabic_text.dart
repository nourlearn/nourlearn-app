/// Loose Arabic matching for search: no diacritics or tatweel, one alef,
/// ة = ه, ى = ي, Arabic-Indic digits as Latin, lower case.
String normalizeArabic(String input) {
  final b = StringBuffer();
  for (final r in input.runes) {
    if ((r >= 0x064B && r <= 0x0652) || r == 0x0640) continue;
    if (r >= 0x0660 && r <= 0x0669) {
      b.writeCharCode(0x30 + r - 0x0660);
      continue;
    }
    b.writeCharCode(switch (r) {
      0x0623 || 0x0625 || 0x0622 => 0x0627,
      0x0629 => 0x0647,
      0x0649 => 0x064A,
      _ => r,
    });
  }
  return b.toString().toLowerCase().trim();
}

/// Every word of [query] appears in [text] (after normalizing both).
bool matchesQuery(String text, String query) {
  final t = normalizeArabic(text);
  final words = normalizeArabic(query).split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  return words.isNotEmpty && words.every(t.contains);
}

/// 'intensive-math-s0-u1-l2' → 'intensive-math'.
String subjectIdOfLesson(String lessonId) => lessonId.split('-').take(2).join('-');
