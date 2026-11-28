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

/// A strip of quick symbols above a text field, with the «∑√» button that
/// opens the full keyboard under it (the teacher's forms). Wrapped in a tap
/// region so pressing a key keeps the field focused.
class MathKeysBar extends StatefulWidget {
  const MathKeysBar({super.key, required this.controller, required this.subjectKey});

  /// Where the symbols go; when null (no field picked yet) the keys are off.
  final TextEditingController? controller;
  final String? subjectKey;

  @override
  State<MathKeysBar> createState() => _MathKeysBarState();
}

class _MathKeysBarState extends State<MathKeysBar> {
  bool _full = false;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    final keys = mathKeysFor(widget.subjectKey);
    final controller = widget.controller;
    return TextFieldTapRegion(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 46,
            child: Row(
              children: [
                MathKeyboardButton(open: _full, onPressed: () => setState(() => _full = !_full)),
                const SizedBox(width: 6),
                Expanded(
                  child: Directionality(
                    // Symbols read left to right, like the equations themselves.
                    textDirection: TextDirection.ltr,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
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
                            onTap: controller == null ? null : () => insertMathKey(controller, k),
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
              ],
            ),
          ),
          if (_full) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: MathKeyboard(controller: controller, subjectKey: widget.subjectKey, height: 240),
            ),
          ],
        ],
      ),
    );
  }
}

// ───────────── The full keyboard ─────────────

/// One tab of the full math keyboard.
@immutable
class MathKeyGroup {
  const MathKeyGroup(this.title, this.keys);

  final String title;
  final List<MathKey> keys;
}

const _groupBasics = MathKeyGroup('أساسيات', [
  MathKey('+', '+'), MathKey('−', '−'), MathKey('×', '×'), MathKey('÷', '÷'), MathKey('=', '='),
  MathKey('≠', '≠'), MathKey('≈', '≈'), MathKey('±', '±'), MathKey('<', '<'), MathKey('>', '>'),
  MathKey('≤', '≤'), MathKey('≥', '≥'), MathKey('( )', '()', caretBack: 1), MathKey('[ ]', '[]', caretBack: 1), MathKey('{ }', '{}', caretBack: 1),
  MathKey('a/b', '()/()', caretBack: 4), MathKey('%', '%'), MathKey('∞', '∞'), MathKey('π', 'π'), MathKey('|x|', '||', caretBack: 1),
  MathKey('n!', '!'), MathKey(';', ' ; '), MathKey('′', '′'), MathKey('°', '°'),
]);

const _groupPowers = MathKeyGroup('أسس وجذور ولوغاريتم', [
  MathKey('x²', '²'), MathKey('x³', '³'), MathKey('xⁿ', '^()', caretBack: 1), MathKey('x⁻¹', '⁻¹'),
  MathKey('√', '√()', caretBack: 1), MathKey('∛', '∛()', caretBack: 1), MathKey('ⁿ√', 'ⁿ√()', caretBack: 1),
  MathKey('eˣ', 'e^()', caretBack: 1), MathKey('e', 'e'), MathKey('10ˣ', '10^()', caretBack: 1), MathKey('aˣ', 'a^()', caretBack: 1),
  MathKey('ln', 'ln()', caretBack: 1), MathKey('log', 'log()', caretBack: 1), MathKey('logₐ', 'log_a()', caretBack: 1),
  MathKey('⁰', '⁰'), MathKey('¹', '¹'), MathKey('⁴', '⁴'), MathKey('⁵', '⁵'), MathKey('⁶', '⁶'), MathKey('ⁿ', 'ⁿ'), MathKey('⁺', '⁺'), MathKey('⁻', '⁻'),
  MathKey('₀', '₀'), MathKey('₁', '₁'), MathKey('₂', '₂'), MathKey('₃', '₃'), MathKey('ₙ', 'ₙ'), MathKey('ₙ₊₁', 'ₙ₊₁'), MathKey('ₙ₋₁', 'ₙ₋₁'),
]);

const _groupTrig = MathKeyGroup('مثلثات', [
  MathKey('sin', 'sin()', caretBack: 1), MathKey('cos', 'cos()', caretBack: 1), MathKey('tan', 'tan()', caretBack: 1), MathKey('cot', 'cot()', caretBack: 1),
  MathKey('sin²', 'sin²()', caretBack: 1), MathKey('cos²', 'cos²()', caretBack: 1),
  MathKey('arcsin', 'arcsin()', caretBack: 1), MathKey('arccos', 'arccos()', caretBack: 1), MathKey('arctan', 'arctan()', caretBack: 1),
  MathKey('π', 'π'), MathKey('π/2', 'π/2'), MathKey('2π', '2π'), MathKey('θ', 'θ'), MathKey('α', 'α'), MathKey('β', 'β'), MathKey('°', '°'), MathKey('rad', ' rad'),
]);

const _groupCalculus = MathKeyGroup('تحليل', [
  MathKey('lim', 'lim(x→) ', caretBack: 2), MathKey('→+∞', '→+∞'), MathKey('→−∞', '→−∞'), MathKey('x→a⁺', '→a⁺'), MathKey('x→a⁻', '→a⁻'),
  MathKey('f′', '′'), MathKey('f″', '″'), MathKey('dy/dx', 'dy/dx'), MathKey('∂', '∂'), MathKey('Δ', 'Δ'),
  MathKey('∫', '∫ () dx', caretBack: 4), MathKey('∫ₐᵇ', '∫_a^b () dx', caretBack: 4), MathKey('dx', ' dx'), MathKey('[F]ₐᵇ', '[]_a^b', caretBack: 5),
  MathKey('∑', '∑'), MathKey('∏', '∏'), MathKey('uₙ', 'uₙ'), MathKey('uₙ₊₁', 'uₙ₊₁'), MathKey('Cₙᵏ', 'Cₙᵏ'), MathKey('Aₙᵏ', 'Aₙᵏ'),
  MathKey('↗', '↗'), MathKey('↘', '↘'), MathKey('f∘g', '∘'),
]);

const _groupVectors = MathKeyGroup('أشعة وهندسة', [
  MathKey('u⃗', 'u⃗'), MathKey('v⃗', 'v⃗'), MathKey('AB⃗', 'AB⃗'), MathKey('x⃗', '⃗'), MathKey('‖u⃗‖', '‖u⃗‖'), MathKey('‖ ‖', '‖‖', caretBack: 1),
  MathKey('(x;y)', '( ; )', caretBack: 4), MathKey('(x;y;z)', '( ; ; )', caretBack: 6), MathKey('i⃗', 'i⃗'), MathKey('j⃗', 'j⃗'), MathKey('k⃗', 'k⃗'),
  MathKey('u⃗·v⃗', ' · '), MathKey('u⃗∧v⃗', ' ∧ '), MathKey('0⃗', '0⃗'),
  MathKey('⊥', '⊥'), MathKey('∥', '∥'), MathKey('∠', '∠'), MathKey('△', '△'), MathKey('≅', '≅'), MathKey('∼', '∼'), MathKey('°', '°'),
]);

const _groupSets = MathKeyGroup('مجموعات ومنطق', [
  MathKey('ℝ', 'ℝ'), MathKey('ℕ', 'ℕ'), MathKey('ℤ', 'ℤ'), MathKey('ℚ', 'ℚ'), MathKey('ℂ', 'ℂ'), MathKey('ℝ*', 'ℝ*'), MathKey('ℝ⁺', 'ℝ⁺'),
  MathKey('∈', '∈'), MathKey('∉', '∉'), MathKey('⊂', '⊂'), MathKey('∪', '∪'), MathKey('∩', '∩'), MathKey('∅', '∅'),
  MathKey(']a;b[', ']  ;  [', caretBack: 6), MathKey('[a;b]', '[  ;  ]', caretBack: 6),
  MathKey('∀', '∀'), MathKey('∃', '∃'), MathKey('⇒', '⇒'), MathKey('⇔', '⇔'), MathKey('¬', '¬'),
]);

const _groupComplex = MathKeyGroup('عقدية', [
  MathKey('i', 'i'), MathKey('z', 'z'), MathKey('z̄', 'z̄'), MathKey('|z|', '|z|'), MathKey('arg', 'arg()', caretBack: 1),
  MathKey('Re', 'Re()', caretBack: 1), MathKey('Im', 'Im()', caretBack: 1), MathKey('e^iθ', 'e^(iθ)'), MathKey('a+ib', 'a + ib'),
  MathKey('r(cos+isin)', 'r(cosθ + i sinθ)'), MathKey('i²=−1', 'i² = −1'),
]);

const _groupGreek = MathKeyGroup('حروف يونانية', [
  MathKey('α', 'α'), MathKey('β', 'β'), MathKey('γ', 'γ'), MathKey('δ', 'δ'), MathKey('Δ', 'Δ'), MathKey('ε', 'ε'), MathKey('θ', 'θ'),
  MathKey('λ', 'λ'), MathKey('μ', 'μ'), MathKey('ρ', 'ρ'), MathKey('σ', 'σ'), MathKey('τ', 'τ'), MathKey('φ', 'φ'), MathKey('ω', 'ω'), MathKey('Ω', 'Ω'),
]);

const _groupPhysics = MathKeyGroup('فيزياء', [
  MathKey('×10ⁿ', '×10^()', caretBack: 1), MathKey('Δt', 'Δt'), MathKey('ΔE', 'ΔE'), MathKey('ω', 'ω'), MathKey('ω₀', 'ω₀'), MathKey('λ', 'λ'),
  MathKey('φ', 'φ'), MathKey('F⃗', 'F⃗'), MathKey('v⃗', 'v⃗'), MathKey('a⃗', 'a⃗'), MathKey('g⃗', 'g⃗'), MathKey('B⃗', 'B⃗'), MathKey('E⃗', 'E⃗'),
  MathKey('m/s', ' m/s'), MathKey('m/s²', ' m/s²'), MathKey('N', ' N'), MathKey('J', ' J'), MathKey('W', ' W'), MathKey('Hz', ' Hz'), MathKey('Ω', ' Ω'),
  MathKey('V', ' V'), MathKey('A', ' A'), MathKey('T', ' T'), MathKey('°C', '°C'), MathKey('K', ' K'), MathKey('∝', '∝'),
]);

const _groupChemistry = MathKeyGroup('كيمياء', [
  MathKey('→', ' → '), MathKey('⇌', ' ⇌ '), MathKey('↑', '↑'), MathKey('↓', '↓'), MathKey('Δ', 'Δ'),
  MathKey('₂', '₂'), MathKey('₃', '₃'), MathKey('₄', '₄'), MathKey('₅', '₅'), MathKey('₆', '₆'),
  MathKey('⁺', '⁺'), MathKey('⁻', '⁻'), MathKey('²⁺', '²⁺'), MathKey('²⁻', '²⁻'), MathKey('³⁺', '³⁺'), MathKey('³⁻', '³⁻'),
  MathKey('H₂O', 'H₂O'), MathKey('H₃O⁺', 'H₃O⁺'), MathKey('OH⁻', 'OH⁻'), MathKey('pH', 'pH'), MathKey('[ ]', '[]', caretBack: 1),
  MathKey('mol/L', ' mol/L'), MathKey('g/mol', ' g/mol'), MathKey('°C', '°C'), MathKey('×10ⁿ', '×10^()', caretBack: 1),
]);

/// Every tab, the subject's own first.
List<MathKeyGroup> mathKeyboardFor(String? subjectKey) {
  const maths = [_groupBasics, _groupPowers, _groupTrig, _groupCalculus, _groupVectors, _groupSets, _groupComplex, _groupGreek];
  return switch (subjectKey) {
    'physics' => [_groupPhysics, _groupBasics, _groupPowers, _groupTrig, _groupVectors, _groupCalculus, _groupGreek],
    'chemistry' => [_groupChemistry, _groupBasics, _groupPowers, _groupGreek],
    'biology' => [MathKeyGroup('أحياء', _biology), _groupBasics, _groupGreek],
    _ => maths,
  };
}

/// The «∑» button that opens the full keyboard.
class MathKeyboardButton extends StatelessWidget {
  const MathKeyboardButton({super.key, required this.open, required this.onPressed});

  final bool open;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: open ? 'العودة إلى لوحة المفاتيح العادية' : 'لوحة الرموز الرياضية',
      child: Material(
        color: open ? scheme.primary : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onPressed,
          child: SizedBox(
            width: 46,
            height: 46,
            child: Center(
              child: open
                  ? Icon(Icons.keyboard_rounded, color: scheme.onPrimary)
                  : Text('∑√', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: scheme.primary)),
            ),
          ),
        ),
      ),
    );
  }
}

/// The full math keyboard: tabs of symbols in a panel that takes the place
/// of the phone keyboard. Keys write at the cursor of [controller].
class MathKeyboard extends StatefulWidget {
  const MathKeyboard({super.key, required this.controller, required this.subjectKey, this.height = 268});

  final TextEditingController? controller;
  final String? subjectKey;
  final double height;

  @override
  State<MathKeyboard> createState() => _MathKeyboardState();
}

class _MathKeyboardState extends State<MathKeyboard> {
  int _tab = 0;

  void _backspace() {
    final c = widget.controller;
    if (c == null || c.text.isEmpty) return;
    final text = c.text;
    final sel = c.selection;
    if (sel.isValid && !sel.isCollapsed) {
      c.value = TextEditingValue(
        text: text.replaceRange(sel.start, sel.end, ''),
        selection: TextSelection.collapsed(offset: sel.start),
      );
      return;
    }
    final end = sel.isValid ? sel.end : text.length;
    if (end == 0) return;
    // Remove one whole character (some symbols are two code units).
    final before = text.substring(0, end).characters.skipLast(1).toString();
    c.value = TextEditingValue(text: before + text.substring(end), selection: TextSelection.collapsed(offset: before.length));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    final groups = mathKeyboardFor(widget.subjectKey);
    final keys = groups[_tab.clamp(0, groups.length - 1)].keys;
    return TextFieldTapRegion(
      child: Container(
        height: widget.height,
        decoration: BoxDecoration(color: scheme.surfaceContainer, border: Border(top: BorderSide(color: palette.border))),
        child: Column(
          children: [
            SizedBox(
              height: 48,
              child: Row(
                children: [
                  Expanded(
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      itemCount: groups.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 6),
                      itemBuilder: (context, i) {
                        final on = i == _tab;
                        return ChoiceChip(
                          label: Text(groups[i].title),
                          selected: on,
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) => setState(() => _tab = i),
                        );
                      },
                    ),
                  ),
                  IconButton(
                    tooltip: 'حذف',
                    onPressed: widget.controller == null ? null : _backspace,
                    icon: Icon(Icons.backspace_outlined, color: scheme.onSurface),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(10, 4, 10, 12),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 76,
                    mainAxisExtent: 46,
                    crossAxisSpacing: 6,
                    mainAxisSpacing: 6,
                  ),
                  itemCount: keys.length,
                  itemBuilder: (context, i) {
                    final k = keys[i];
                    return Material(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(11),
                      child: InkWell(
                        canRequestFocus: false,
                        borderRadius: BorderRadius.circular(11),
                        onTap: widget.controller == null ? null : () => insertMathKey(widget.controller!, k),
                        child: Container(
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(11), border: Border.all(color: palette.border)),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(k.label, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
