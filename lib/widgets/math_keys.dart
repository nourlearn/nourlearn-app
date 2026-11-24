import 'package:flutter/material.dart';

import '../app/theme.dart';

/// One button of the symbols keyboard: [insert] goes in at the cursor, and
/// the cursor then moves back [caretBack] characters (inside the brackets).
@immutable
class MathKey {
  const MathKey(this.label, this.insert, {this.caretBack = 0});

  final String label;
  final String insert;
  final int caretBack;
}

const _common = [
  MathKey('√', '√()', caretBack: 1),
  MathKey('x²', '²'),
  MathKey('x³', '³'),
  MathKey('xⁿ', '^()', caretBack: 1),
  MathKey('a/b', '()/()', caretBack: 4),
  MathKey('π', 'π'),
  MathKey('×', '×'),
  MathKey('÷', '÷'),
  MathKey('±', '±'),
  MathKey('≤', '≤'),
  MathKey('≥', '≥'),
  MathKey('≠', '≠'),
  MathKey('≈', '≈'),
  MathKey('∞', '∞'),
];

const _math = [
  MathKey('∫', '∫ () dx', caretBack: 4),
  MathKey('lim', 'lim(x→) ', caretBack: 2),
  MathKey('f′', '′'),
  MathKey('sin', 'sin()', caretBack: 1),
  MathKey('cos', 'cos()', caretBack: 1),
  MathKey('tan', 'tan()', caretBack: 1),
  MathKey('ln', 'ln()', caretBack: 1),
  MathKey('eˣ', 'e^()', caretBack: 1),
  MathKey('|x|', '||', caretBack: 1),
  MathKey('→', '→'),
  MathKey('∈', '∈'),
  MathKey('ℝ', 'ℝ'),
  MathKey('∑', '∑'),
  MathKey('Δ', 'Δ'),
  MathKey('θ', 'θ'),
  MathKey('i', 'i'),
];

const _physics = [
  MathKey('Δ', 'Δ'),
  MathKey('θ', 'θ'),
  MathKey('ω', 'ω'),
  MathKey('λ', 'λ'),
  MathKey('μ', 'μ'),
  MathKey('α', 'α'),
  MathKey('β', 'β'),
  MathKey('φ', 'φ'),
  MathKey('Ω', 'Ω'),
  MathKey('°', '°'),
  MathKey('→', '→'),
  MathKey('·', '·'),
  MathKey('∝', '∝'),
  MathKey('sin', 'sin()', caretBack: 1),
  MathKey('cos', 'cos()', caretBack: 1),
  MathKey('10ⁿ', '×10^()', caretBack: 1),
  MathKey('∫', '∫ () dt', caretBack: 4),
];

const _chemistry = [
  MathKey('→', ' → '),
  MathKey('⇌', ' ⇌ '),
  MathKey('↑', '↑'),
  MathKey('↓', '↓'),
  MathKey('₂', '₂'),
  MathKey('₃', '₃'),
  MathKey('₄', '₄'),
  MathKey('₅', '₅'),
  MathKey('₆', '₆'),
  MathKey('⁺', '⁺'),
  MathKey('⁻', '⁻'),
  MathKey('²⁺', '²⁺'),
  MathKey('²⁻', '²⁻'),
  MathKey('³⁺', '³⁺'),
  MathKey('Δ', 'Δ'),
  MathKey('°', '°'),
  MathKey('×', '×'),
  MathKey('≈', '≈'),
  MathKey('10ⁿ', '×10^()', caretBack: 1),
];

const _biology = [
  MathKey('→', ' → '),
  MathKey('♂', '♂'),
  MathKey('♀', '♀'),
  MathKey('×', '×'),
  MathKey('₂', '₂'),
  MathKey('%', '%'),
  MathKey('°', '°'),
  MathKey('μ', 'μ'),
];

/// Subjects that need the keyboard (Arabic and English don't).
bool hasMathKeys(String? subjectKey) => const {'math', 'physics', 'chemistry', 'biology'}.contains(subjectKey);

/// The keys for a subject: chemistry gets reaction arrows and small digits
/// (H₂O), maths gets ∫, lim and the functions (guide, section 7).
List<MathKey> mathKeysFor(String? subjectKey) => switch (subjectKey) {
      'chemistry' => _chemistry,
      'physics' => [..._common.take(6), ..._physics, ..._common.skip(6)],
      'biology' => _biology,
      _ => [..._common.take(6), ..._math, ..._common.skip(6)],
    };

/// Puts [key] at the cursor (or at the end if the field was never tapped).
void insertMathKey(TextEditingController c, MathKey key) {
  final text = c.text;
  final sel = c.selection;
  final start = sel.isValid ? sel.start : text.length;
  final end = sel.isValid ? sel.end : text.length;
  final next = text.replaceRange(start, end, key.insert);
  final caret = start + key.insert.length - key.caretBack;
  c.value = TextEditingValue(text: next, selection: TextSelection.collapsed(offset: caret));
}

/// A strip of symbol buttons above a text field. Wrapped in a tap region so
/// pressing a key keeps the field focused and the phone keyboard open.
class MathKeysBar extends StatelessWidget {
  const MathKeysBar({super.key, required this.controller, required this.subjectKey});

  /// Where the symbols go; when null (no field picked yet) the keys are off.
  final TextEditingController? controller;
  final String? subjectKey;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    final keys = mathKeysFor(subjectKey);
    return TextFieldTapRegion(
      child: SizedBox(
        height: 40,
        child: Directionality(
          // Symbols read left to right, like the equations themselves.
          textDirection: TextDirection.ltr,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 2),
            itemCount: keys.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (context, i) {
              final k = keys[i];
              return Material(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  canRequestFocus: false,
                  borderRadius: BorderRadius.circular(10),
                  onTap: controller == null ? null : () => insertMathKey(controller!, k),
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 42),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: palette.border),
                    ),
                    child: Text(k.label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
