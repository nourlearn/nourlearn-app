import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/digits.dart';

/// Motion toolkit (guide v1.6): every screen enters, every tap answers, and
/// numbers count. All of it stops when the phone asks for reduced motion.

final bool _inTests = !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

/// True when the phone asks for less motion, and in widget tests (endless
/// loops would never let a test settle).
bool reduceMotion(BuildContext context) => _inTests || (MediaQuery.maybeDisableAnimationsOf(context) ?? false);

const _spring = Cubic(0.2, 0.9, 0.25, 1.15);

/// Shrinks a little under the finger and springs back.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.scale = 0.96, this.semanticLabel});

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final String? semanticLabel;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onTap == null || _down == v) return;
    setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: widget.onTap != null,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _down ? widget.scale : 1,
          duration: Duration(milliseconds: _down ? 90 : 260),
          curve: _down ? Curves.easeOut : _spring,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Fades and rises into place, after [delay] (for staggered lists).
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({super.key, required this.child, this.delay = Duration.zero, this.offset = 18});

  final Widget child;
  final Duration delay;
  final double offset;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final _total = widget.delay + const Duration(milliseconds: 560);
  late final _c = AnimationController(vsync: this, duration: _total)..forward();
  late final _start = widget.delay.inMilliseconds / _total.inMilliseconds;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return widget.child;
    final t = CurvedAnimation(parent: _c, curve: Interval(_start, 1));
    final spring = CurvedAnimation(parent: _c, curve: Interval(_start, 1, curve: _spring));
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => Opacity(
        opacity: t.value.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, widget.offset * (1 - spring.value)), child: child),
      ),
      child: widget.child,
    );
  }
}

/// Writes [text] letter by letter, with a blinking caret while typing.
class TypewriterText extends StatefulWidget {
  const TypewriterText(this.text, {super.key, this.style, this.delay = Duration.zero, this.speed = const Duration(milliseconds: 65)});

  final String text;
  final TextStyle? style;
  final Duration delay;
  final Duration speed;

  @override
  State<TypewriterText> createState() => _TypewriterTextState();
}

class _TypewriterTextState extends State<TypewriterText> {
  int _n = 0;
  Timer? _t;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_t != null || reduceMotion(context)) return;
    _t = Timer(widget.delay, () {
      _t = Timer.periodic(widget.speed, (t) {
        if (!mounted) return t.cancel();
        setState(() => _n++);
        if (_n >= widget.text.characters.length) t.cancel();
      });
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final all = widget.text.characters;
    final shown = reduceMotion(context) ? widget.text : all.take(_n).toString();
    final typing = !reduceMotion(context) && _n < all.length;
    return Semantics(
      label: widget.text,
      child: ExcludeSemantics(child: Text('$shown${typing ? '|' : ''}', style: widget.style)),
    );
  }
}

/// Cycles through [words], each one sliding up and out.
class RotatingWord extends StatefulWidget {
  const RotatingWord({super.key, required this.words, this.style, this.every = const Duration(milliseconds: 2200)});

  final List<String> words;
  final TextStyle? style;
  final Duration every;

  @override
  State<RotatingWord> createState() => _RotatingWordState();
}

class _RotatingWordState extends State<RotatingWord> {
  int _i = 0;
  Timer? _t;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_t != null || reduceMotion(context)) return;
    _t = Timer.periodic(widget.every, (_) {
      if (mounted && widget.words.length > 1) setState(() => _i = (_i + 1) % widget.words.length);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.words.isEmpty) return const SizedBox.shrink();
    final word = widget.words[_i % widget.words.length];
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      switchInCurve: _spring,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, anim) => ClipRect(
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.6), end: Offset.zero).animate(anim),
          child: FadeTransition(opacity: anim, child: child),
        ),
      ),
      layoutBuilder: (current, previous) => Stack(alignment: AlignmentDirectional.centerStart, children: [...previous, if (current != null) current]),
      child: Text(word, key: ValueKey(word), style: widget.style),
    );
  }
}

/// A ring that fills to [value] (0–1) with its percent counting up inside
/// (white on the hero gradient by default).
class CountUpRing extends StatelessWidget {
  const CountUpRing({super.key, required this.value, this.size = 66, this.stroke = 7, this.color = Colors.white, this.track, this.textStyle});

  final double value;
  final double size;
  final double stroke;
  final Color color;
  final Color? track;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: v),
      duration: reduceMotion(context) ? Duration.zero : const Duration(milliseconds: 1500),
      curve: Curves.easeOutCubic,
      builder: (context, x, _) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(x, stroke, color, track ?? color.withValues(alpha: 0.25)),
          child: Center(
            child: Text(
              '${arabicDigits((x * 100).round().toString())}٪',
              style: textStyle ?? TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: size * 0.24),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.v, this.stroke, this.color, this.track);

  final double v;
  final double stroke;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    final rect = r.deflate(stroke / 2);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, p..color = track);
    if (v > 0) canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * v, false, p..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.v != v || old.color != color;
}

/// A rounded bar that fills to [value] when it appears.
class AnimatedBar extends StatelessWidget {
  const AnimatedBar({super.key, required this.value, required this.color, this.height = 6, this.track, this.delay = Duration.zero});

  final double value;
  final Color color;
  final double height;
  final Color? track;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: Container(
        height: height,
        color: track ?? NoorPalette.of(context).border,
        alignment: AlignmentDirectional.centerStart,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
          duration: reduceMotion(context) ? Duration.zero : const Duration(milliseconds: 1300) + delay,
          curve: Interval(
            delay.inMilliseconds / (1300 + delay.inMilliseconds),
            1,
            curve: Curves.easeOutCubic,
          ),
          builder: (context, x, _) => FractionallySizedBox(
            widthFactor: x,
            child: Container(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(height))),
          ),
        ),
      ),
    );
  }
}

/// Three dots bouncing in turn ("someone is typing").
class TypingDots extends StatefulWidget {
  const TypingDots({super.key, this.color, this.size = 6});

  final Color? color;
  final double size;

  @override
  State<TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<TypingDots> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!reduceMotion(context) && !_c.isAnimating) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? NoorPalette.of(context).muted;
    return Semantics(
      label: 'يكتب الآن',
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1.5),
                child: Transform.translate(
                  offset: Offset(0, -5 * math.max(0, math.sin((_c.value - i * 0.13) * math.pi * 2))),
                  child: Container(width: widget.size, height: widget.size, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A ring that keeps rippling out of a child (the tutor is "awake").
class PulseRing extends StatefulWidget {
  const PulseRing({super.key, required this.child, required this.color, this.radius = 18});

  final Widget child;
  final Color color;
  final double radius;

  @override
  State<PulseRing> createState() => _PulseRingState();
}

class _PulseRingState extends State<PulseRing> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!reduceMotion(context) && !_c.isAnimating) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: Transform.scale(
              scale: 0.9 + 0.35 * _c.value,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.radius + 4),
                  border: Border.all(color: widget.color.withValues(alpha: 0.7 * (1 - _c.value)), width: 2),
                ),
              ),
            ),
          ),
          child!,
        ],
      ),
      child: widget.child,
    );
  }
}

/// Shakes sideways each time [trigger] changes (a wrong answer).
class Shake extends StatefulWidget {
  const Shake({super.key, required this.trigger, required this.child});

  final int trigger;
  final Widget child;

  @override
  State<Shake> createState() => _ShakeState();
}

class _ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

  @override
  void didUpdateWidget(Shake old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => Transform.translate(
        offset: Offset(math.sin(_c.value * math.pi * 6) * 8 * (1 - _c.value), 0),
        child: child,
      ),
      child: widget.child,
    );
  }
}

/// A short burst of coloured paper over the whole screen (a right answer,
/// a finished lesson, a new subscription).
void showConfetti(BuildContext context) {
  if (reduceMotion(context)) return;
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;
  late OverlayEntry entry;
  entry = OverlayEntry(builder: (_) => _Confetti(onDone: () => entry.remove()));
  overlay.insert(entry);
}

class _Confetti extends StatefulWidget {
  const _Confetti({required this.onDone});

  final VoidCallback onDone;

  @override
  State<_Confetti> createState() => _ConfettiState();
}

class _Piece {
  _Piece(math.Random r)
      : vx = (r.nextDouble() - 0.5) * 11,
        vy = -r.nextDouble() * 13 - 4,
        size = r.nextDouble() * 6 + 4,
        spin = (r.nextDouble() - 0.5) * 0.3,
        color = _colors[r.nextInt(_colors.length)];

  static const _colors = [NoorColors.blue, NoorColors.violet, NoorColors.mint, NoorColors.orange, NoorColors.sun, NoorColors.red];

  double x = 0, y = 0, a = 0;
  final double vx, vy, size, spin;
  final Color color;
}

class _ConfettiState extends State<_Confetti> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onDone();
    })
    ..forward();
  final _pieces = List.generate(110, (_) => _Piece(math.Random()));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(size: Size.infinite, painter: _ConfettiPainter(_pieces, _c.value)),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.pieces, this.t);

  final List<_Piece> pieces;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final frames = t * 110;
    final paint = Paint();
    for (final p in pieces) {
      final x = size.width / 2 + p.vx * frames;
      final y = size.height * 0.45 + p.vy * frames + 0.175 * frames * frames;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.spin * frames);
      paint.color = p.color.withValues(alpha: (1 - t * 0.6).clamp(0.0, 1.0));
      canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 1.6), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => true;
}

/// "+20" floating up and fading (points earned).
void showFloatingText(BuildContext context, String text, {Color color = NoorColors.mint}) {
  if (reduceMotion(context)) return;
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => IgnorePointer(
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 1200),
          onEnd: () => entry.remove(),
          builder: (context, t, _) => Opacity(
            opacity: t < 0.3 ? t / 0.3 : (1 - t) / 0.7,
            child: Transform.translate(
              offset: Offset(0, 20 - 90 * t),
              child: Text(
                text,
                style: TextStyle(fontFamily: NoorFonts.body, fontSize: 38, fontWeight: FontWeight.w700, color: color, decoration: TextDecoration.none),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  overlay.insert(entry);
}

/// Days · hours · minutes · seconds to [target], ticking every second.
class LiveCountdown extends StatefulWidget {
  const LiveCountdown({super.key, required this.target});

  final DateTime target;

  @override
  State<LiveCountdown> createState() => _LiveCountdownState();
}

class _LiveCountdownState extends State<LiveCountdown> {
  Timer? _t;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_t != null || reduceMotion(context)) return;
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    var s = widget.target.difference(DateTime.now()).inSeconds;
    if (s < 0) s = 0;
    final parts = [('يوم', s ~/ 86400), ('ساعة', s % 86400 ~/ 3600), ('دقيقة', s % 3600 ~/ 60), ('ثانية', s % 60)];
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (label, v) in parts)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              constraints: const BoxConstraints(minWidth: 42),
              padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
              decoration: BoxDecoration(color: scheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(10)),
              child: Column(
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (c, a) => SlideTransition(
                      position: Tween(begin: const Offset(0, -0.5), end: Offset.zero).animate(a),
                      child: FadeTransition(opacity: a, child: c),
                    ),
                    child: Text(
                      arabicDigits(v.toString().padLeft(2, '0')),
                      key: ValueKey('$label$v'),
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: palette.accentText),
                    ),
                  ),
                  Text(label, style: TextStyle(fontSize: 10, color: palette.muted)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Reveals [text] word by word, as if being written now (the tutor's newest
/// answer). Selectable once finished.
class StreamingText extends StatefulWidget {
  const StreamingText(this.text, {super.key, this.style, this.speed = const Duration(milliseconds: 55)});

  final String text;
  final TextStyle? style;
  final Duration speed;

  @override
  State<StreamingText> createState() => _StreamingTextState();
}

class _StreamingTextState extends State<StreamingText> {
  late final List<String> _words = widget.text.split(RegExp(r'(?<=\s)'));
  int _n = 0;
  Timer? _t;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_t != null) return;
    if (reduceMotion(context)) {
      _n = _words.length;
      return;
    }
    _t = Timer.periodic(widget.speed, (t) {
      if (!mounted) return t.cancel();
      setState(() => _n++);
      if (_n >= _words.length) t.cancel();
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_n >= _words.length) return SelectableText(widget.text, style: widget.style);
    return Semantics(
      label: widget.text,
      child: ExcludeSemantics(child: Text(_words.take(_n).join(), style: widget.style)),
    );
  }
}
