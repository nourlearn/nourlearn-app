import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

/// Shows text with maths written the way a textbook prints it (guide v1.8):
/// what the student types with the math keyboard in a linear form
/// (2^(x), (a)/(b), √(x), log_a(x), lim(x→2), ∫_a^b) is drawn with raised
/// powers, stacked fractions and real root signs, inside Arabic sentences.
///
///   x^(2)  x^2     → x²
///   x_(n)  u_n     → small index below
///   (a)/(b)        → stacked fraction
///   √(…) ∛(…) ⁿ√(…) → root sign over the expression
///   log_a(…)       → log with a small a
///   lim(x→a)       → «lim» with «x→a» under it
///   ∫_a^b          → ∫ with its bounds
class MathText extends StatelessWidget {
  const MathText(this.text, {super.key, this.style, this.textAlign = TextAlign.start, this.selectable = false});

  final String text;
  final TextStyle? style;
  final TextAlign textAlign;

  /// Lets the student long-press to copy (plain text is what gets copied).
  final bool selectable;

  /// True when [text] has something MathText draws differently from plain text.
  static bool hasMath(String text) =>
      RegExp(r'\^|_\(|_[a-zA-Z0-9]|√|∛|\)/\(|lim\(|∫').hasMatch(text) || latexParts(text).length > 1;

  /// Splits on `$…$` (guide v1.13): odd parts are LaTeX. An unmatched `$`
  /// stays plain text (pure, tested).
  static List<String> latexParts(String text) {
    final parts = <String>[];
    var rest = text;
    while (true) {
      final a = rest.indexOf(r'$');
      if (a < 0) break;
      final b = rest.indexOf(r'$', a + 1);
      if (b < 0) break;
      parts
        ..add(rest.substring(0, a))
        ..add(rest.substring(a + 1, b));
      rest = rest.substring(b + 1);
    }
    parts.add(rest);
    return parts;
  }

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style.merge(style);
    final parts = latexParts(text);
    if (parts.length > 1) {
      // Real LaTeX between dollars; the linear notation still works around it.
      return Text.rich(
        TextSpan(style: base, children: [
          for (var i = 0; i < parts.length; i++)
            if (i.isEven)
              TextSpan(children: _spans(_Parser(parts[i]).parse(), base))
            else
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Math.tex(
                    parts[i],
                    textStyle: base,
                    onErrorFallback: (_) => Text('\$${parts[i]}\$', style: base),
                  ),
                ),
              ),
        ]),
        textAlign: textAlign,
      );
    }
    final nodes = _Parser(text).parse();
    final span = TextSpan(style: base, children: _spans(nodes, base));
    if (selectable && !hasMath(text)) return SelectableText(text, style: base, textAlign: textAlign);
    return Text.rich(span, textAlign: textAlign);
  }
}

// ───────────── Parsing ─────────────

sealed class _Node {}

class _Plain extends _Node {
  _Plain(this.text);
  final String text;
}

class _Sup extends _Node {
  _Sup(this.body);
  final List<_Node> body;
}

class _Sub extends _Node {
  _Sub(this.body);
  final List<_Node> body;
}

class _Frac extends _Node {
  _Frac(this.top, this.bottom);
  final List<_Node> top;
  final List<_Node> bottom;
}

class _Root extends _Node {
  _Root(this.index, this.body);
  final String? index;
  final List<_Node> body;
}

/// A big operator (lim, ∫, log) with small text under and/or over it.
class _Op extends _Node {
  _Op(this.op, {this.under, this.over, this.side = false});
  final String op;
  final List<_Node>? under;
  final List<_Node>? over;

  /// Bounds beside the sign (∫, log) rather than under it (lim).
  final bool side;
}

class _Parser {
  _Parser(this.s);

  final String s;
  int i = 0;

  List<_Node> parse() => _seq();

  bool _at(String p) => s.startsWith(p, i);

  /// Reads up to the bracket that closes the one just consumed.
  String _group() {
    var depth = 1;
    final start = i;
    while (i < s.length) {
      final c = s[i];
      if (c == '(') depth++;
      if (c == ')') {
        depth--;
        if (depth == 0) {
          final inner = s.substring(start, i);
          i++;
          return inner;
        }
      }
      i++;
    }
    return s.substring(start); // unclosed (still being typed): take the rest
  }

  /// A power or index: «(…)» or one letter/number.
  List<_Node>? _script() {
    if (i >= s.length) return null;
    if (s[i] == '(') {
      i++;
      return _Parser(_group()).parse();
    }
    final m = RegExp(r'[A-Za-z0-9α-ωΑ-Ω∞πθ+\-−]+').matchAsPrefix(s, i);
    if (m == null) return null;
    // One sign plus a number/letter run: x^-1, x^2n, e^x.
    var end = m.end;
    final first = s[i];
    if (first != '-' && first != '−' && first != '+') {
      final run = RegExp(r'[A-Za-z0-9α-ωΑ-Ω∞πθ]+').matchAsPrefix(s, i)!;
      end = run.end;
    } else {
      final run = RegExp(r'[+\-−][A-Za-z0-9α-ωΑ-Ω∞πθ]+').matchAsPrefix(s, i);
      if (run == null) return null;
      end = run.end;
    }
    final text = s.substring(i, end);
    i = end;
    return [_Plain(text)];
  }

  List<_Node> _seq() {
    final out = <_Node>[];
    final buf = StringBuffer();
    void flush() {
      if (buf.isNotEmpty) {
        out.add(_Plain(buf.toString()));
        buf.clear();
      }
    }

    while (i < s.length) {
      // (a)/(b): a fraction.
      if (s[i] == '(') {
        final save = i;
        i++;
        final top = _group();
        if (_at('/(')) {
          i += 2;
          final bottom = _group();
          flush();
          out.add(_Frac(_Parser(top).parse(), _Parser(bottom).parse()));
          continue;
        }
        i = save;
      }
      if (_at('^')) {
        i++;
        final sup = _script();
        if (sup != null) {
          flush();
          out.add(_Sup(sup));
          continue;
        }
        buf.write('^');
        continue;
      }
      if (_at('_') && i + 1 < s.length) {
        i++;
        final sub = _script();
        if (sub != null) {
          flush();
          out.add(_Sub(sub));
          continue;
        }
        buf.write('_');
        continue;
      }
      // Roots: √(…), ∛(…), ⁿ√(…).
      var root = false;
      for (final (mark, index) in const [('ⁿ√(', 'n'), ('√(', null), ('∛(', '3')]) {
        if (_at(mark)) {
          i += mark.length;
          flush();
          out.add(_Root(index, _Parser(_group()).parse()));
          root = true;
          break;
        }
      }
      if (root) continue;
      // lim(x→a)
      if (_at('lim(')) {
        i += 4;
        flush();
        out.add(_Op('lim', under: _Parser(_group()).parse()));
        continue;
      }
      // ∫_a^b
      if (_at('∫_')) {
        i += 2;
        final under = _script();
        List<_Node>? over;
        if (_at('^')) {
          i++;
          over = _script();
        }
        flush();
        out.add(_Op('∫', under: under, over: over, side: true));
        continue;
      }
      // log_a
      if (_at('log_')) {
        i += 4;
        final under = _script();
        flush();
        out.add(_Op('log', under: under, side: true));
        continue;
      }
      buf.write(s[i]);
      i++;
    }
    flush();
    return out;
  }
}

// ───────────── Drawing ─────────────

List<InlineSpan> _spans(List<_Node> nodes, TextStyle style) => [for (final n in nodes) _span(n, style)];

TextStyle _small(TextStyle s) => s.copyWith(fontSize: (s.fontSize ?? 15) * 0.7, height: 1.1);

Widget _row(List<_Node> nodes, TextStyle style) => Directionality(
      textDirection: TextDirection.ltr,
      child: Text.rich(TextSpan(style: style, children: _spans(nodes, style))),
    );

InlineSpan _span(_Node n, TextStyle style) {
  final fs = style.fontSize ?? 15;
  switch (n) {
    case _Plain(:final text):
      return TextSpan(text: text);
    case _Sup(:final body):
      return WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: Transform.translate(offset: Offset(0, -fs * 0.42), child: _row(body, _small(style))),
      );
    case _Sub(:final body):
      return WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: Transform.translate(offset: Offset(0, fs * 0.22), child: _row(body, _small(style))),
      );
    case _Frac(:final top, :final bottom):
      final inner = style.copyWith(fontSize: fs * 0.88, height: 1.15);
      return WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
          child: IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: _row(top, inner)),
                Container(height: 1.4, margin: const EdgeInsets.symmetric(vertical: 2), color: style.color ?? Colors.black),
                Center(child: _row(bottom, inner)),
              ],
            ),
          ),
        ),
      );
    case _Root(:final index, :final body):
      return WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (index != null)
                Padding(padding: EdgeInsets.only(bottom: fs * 0.55), child: Text(index, style: _small(_small(style)))),
              Text('√', style: style.copyWith(fontSize: fs * 1.15, height: 1.1)),
              Container(
                padding: const EdgeInsets.only(left: 1, right: 2, top: 1),
                decoration: BoxDecoration(border: Border(top: BorderSide(color: style.color ?? Colors.black, width: 1.4))),
                child: _row(body, style),
              ),
            ],
          ),
        ),
      );
    case _Op(:final op, :final under, :final over, :final side):
      final big = style.copyWith(fontSize: op == '∫' ? fs * 1.45 : fs, height: 1.1);
      final small = _small(style);
      return WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: side
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(op, style: big),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (over != null) _row(over, small),
                        if (over != null && under != null) SizedBox(height: fs * 0.5),
                        if (under != null) Padding(padding: EdgeInsets.only(top: over == null ? fs * 0.5 : 0), child: _row(under, small)),
                      ],
                    ),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(op, style: big),
                    if (under != null) _row(under, small),
                  ],
                ),
        ),
      );
  }
}
