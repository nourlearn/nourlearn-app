import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/motion.dart';

/// The opening scene (guide v1.7), about ten seconds, every launch:
/// subject books fall into a staircase, the sun (the dot of «ن») climbs it
/// book by book, the university appears at the top and a graduation cap
/// lands on the sun; then the logo. «تخطّي» ends it at any moment.
class IntroGate extends StatefulWidget {
  const IntroGate({super.key, required this.child});

  final Widget child;

  @override
  State<IntroGate> createState() => _IntroGateState();
}

class _IntroGateState extends State<IntroGate> {
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    if (_done || reduceMotion(context)) return widget.child;
    return Stack(
      children: [
        widget.child,
        Positioned.fill(child: IntroScene(onDone: () => setState(() => _done = true))),
      ],
    );
  }
}

class IntroScene extends StatefulWidget {
  const IntroScene({super.key, required this.onDone});

  final VoidCallback onDone;

  static const length = Duration(seconds: 10);

  @override
  State<IntroScene> createState() => _IntroSceneState();
}

class _IntroSceneState extends State<IntroScene> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: IntroScene.length)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onDone();
    })
    ..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _skip() {
    // A quick fade instead of a cut.
    if (_c.value < 0.95) _c.animateTo(1, duration: const Duration(milliseconds: 350));
  }

  static double _seg(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        final fadeOut = 1 - _seg(t, 0.95, 1);
        final scene = 1 - _seg(t, 0.80, 0.88);
        final logo = _seg(t, 0.84, 0.92);
        final caption = switch (t) {
          < 0.33 => 'كل درس… كتاب',
          < 0.60 => 'وكل كتاب درجة بتطلّعك لفوق',
          < 0.82 => 'لحد ما توصل للجامعة',
          _ => '',
        };
        return Opacity(
          opacity: fadeOut,
          child: Material(
            type: MaterialType.transparency,
            child: DecoratedBox(
              decoration: const BoxDecoration(gradient: NoorColors.splashGradient),
              child: SafeArea(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Opacity(
                        opacity: scene,
                        child: CustomPaint(painter: _ScenePainter(t, Directionality.of(context))),
                      ),
                    ),
                    // Caption.
                    PositionedDirectional(
                      top: 70,
                      start: 24,
                      end: 24,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 450),
                        transitionBuilder: (c, a) => FadeTransition(
                          opacity: a,
                          child: SlideTransition(position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(a), child: c),
                        ),
                        child: Text(
                          caption,
                          key: ValueKey(caption),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Colors.white, height: 1.4),
                        ),
                      ),
                    ),
                    // The logo at the end.
                    if (logo > 0)
                      Center(
                        child: Opacity(
                          opacity: logo,
                          child: Transform.scale(
                            scale: 0.6 + 0.4 * Curves.elasticOut.transform(logo),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const NoorLogo(size: 120, glow: true),
                                const SizedBox(height: 20),
                                const Text('منصة نور', style: TextStyle(fontSize: 38, fontWeight: FontWeight.w700, color: Colors.white)),
                                const SizedBox(height: 6),
                                Text('أستاذك معك، بأي ساعة', style: TextStyle(fontSize: 19, color: Colors.white.withValues(alpha: 0.88))),
                              ],
                            ),
                          ),
                        ),
                      ),
                    PositionedDirectional(
                      top: 12,
                      end: 12,
                      child: TextButton(
                        onPressed: _skip,
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: Colors.white.withValues(alpha: 0.14),
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                        ),
                        child: const Text('تخطّي', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.t, this.dir);

  final double t;
  final TextDirection dir;

  static const _books = [
    ('الرياضيات', NoorColors.blue),
    ('الفيزياء', NoorColors.violet),
    ('الكيمياء', NoorColors.orange),
    ('الأحياء', NoorColors.mint),
    ('العربي', NoorColors.red),
  ];

  static double _seg(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // The staircase climbs from the bottom start corner to the top end.
    final unit = math.min(w / 6.4, h / 9);
    final bookW = unit * 1.55;
    final bookH = unit * 0.42;
    final stepX = unit * 0.95;
    final stepY = unit * 0.95;
    final ground = h * 0.80;
    final total = stepX * (_books.length - 1) + bookW;
    final left = (w - total) / 2 - unit * 0.3;
    final rtl = dir == TextDirection.rtl;
    double xOf(double x) => rtl ? w - x : x; // mirror for Arabic: climbs right→left

    // Soft stars in the background.
    final star = Paint()..color = Colors.white.withValues(alpha: 0.18);
    final rnd = math.Random(7);
    for (var i = 0; i < 40; i++) {
      final sx = rnd.nextDouble() * w;
      final sy = rnd.nextDouble() * h * 0.7;
      final r = 0.8 + rnd.nextDouble() * 1.6;
      final tw = 0.5 + 0.5 * math.sin(t * 20 + i);
      canvas.drawCircle(Offset(sx, sy), r * tw, star);
    }

    // Ground line.
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.08, ground + bookH * 0.1, w * 0.84, 3), const Radius.circular(2)),
      Paint()..color = Colors.white.withValues(alpha: 0.25),
    );

    final stepTops = <Offset>[];
    for (var i = 0; i < _books.length; i++) {
      final (name, color) = _books[i];
      final fall = _seg(t, 0.04 + i * 0.055, 0.04 + i * 0.055 + 0.09);
      final x = left + i * stepX;
      final restY = ground - (i + 1) * stepY + (stepY - bookH);
      final y = restY - (1 - Curves.bounceOut.transform(fall)) * h * 0.8;
      final cx = xOf(x + bookW / 2);
      stepTops.add(Offset(cx, restY));
      if (fall <= 0) continue;
      final rect = Rect.fromCenter(center: Offset(cx, y + bookH / 2), width: bookW, height: bookH);
      // Pillar of the step (so the stairs stand on the ground).
      if (fall >= 1) {
        final pillar = Rect.fromLTRB(rect.left + bookW * 0.12, rect.bottom, rect.right - bookW * 0.12, ground + bookH * 0.1);
        canvas.drawRect(pillar, Paint()..color = Colors.white.withValues(alpha: 0.06));
      }
      // Shadow, cover, pages edge, spine band.
      canvas.drawRRect(RRect.fromRectAndRadius(rect.shift(const Offset(0, 5)), const Radius.circular(7)), Paint()..color = Colors.black.withValues(alpha: 0.22));
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(7)), Paint()..color = color);
      final pages = Rect.fromLTWH(rect.left + 6, rect.top + bookH * 0.22, rect.width - 12, bookH * 0.22);
      canvas.drawRRect(RRect.fromRectAndRadius(pages, const Radius.circular(3)), Paint()..color = Colors.white.withValues(alpha: 0.9));
      final band = Rect.fromLTWH(rtl ? rect.right - bookW * 0.16 : rect.left + bookW * 0.08, rect.top, bookW * 0.08, bookH);
      canvas.drawRect(band, Paint()..color = Colors.white.withValues(alpha: 0.35));
      final tp = TextPainter(
        text: TextSpan(text: name, style: TextStyle(fontFamily: NoorFonts.body, fontSize: bookH * 0.34, fontWeight: FontWeight.w700, color: Colors.white)),
        textDirection: TextDirection.rtl,
      )..layout(maxWidth: rect.width - 10);
      tp.paint(canvas, Offset(rect.center.dx - tp.width / 2, rect.top + bookH * 0.48));
    }

    // The university at the top end.
    final uni = _seg(t, 0.52, 0.64);
    final top = stepTops.last;
    final uniW = unit * 2.2;
    final uniH = unit * 1.6;
    final uniCenter = Offset(top.dx + (rtl ? -1 : 1) * (bookW / 2 + uniW * 0.15), top.dy - uniH * 0.5 - unit * 0.9);
    if (uni > 0) {
      final a = Curves.easeOut.transform(uni);
      final p = Paint()..color = Colors.white.withValues(alpha: 0.92 * a);
      final base = Rect.fromCenter(center: uniCenter.translate(0, uniH * 0.42 + (1 - a) * 20), width: uniW, height: uniH * 0.14);
      canvas.drawRRect(RRect.fromRectAndRadius(base, const Radius.circular(3)), p);
      final colTop = base.top - uniH * 0.5;
      for (var k = 0; k < 4; k++) {
        final cx = base.left + uniW * (0.16 + k * 0.227);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - uniW * 0.04, colTop, uniW * 0.08, base.top - colTop), const Radius.circular(2)), p);
      }
      final beam = Rect.fromLTWH(base.left + uniW * 0.04, colTop - uniH * 0.08, uniW * 0.92, uniH * 0.08);
      canvas.drawRect(beam, p);
      final roof = Path()
        ..moveTo(base.left, beam.top)
        ..lineTo(base.center.dx, beam.top - uniH * 0.3)
        ..lineTo(base.right, beam.top)
        ..close();
      canvas.drawPath(roof, p);
      // A glowing door.
      final door = Rect.fromCenter(center: Offset(base.center.dx, base.top - uniH * 0.16), width: uniW * 0.14, height: uniH * 0.3);
      canvas.drawRRect(
        RRect.fromRectAndCorners(door, topLeft: Radius.circular(uniW * 0.07), topRight: Radius.circular(uniW * 0.07)),
        Paint()..color = NoorColors.sun.withValues(alpha: a),
      );
      final label = TextPainter(
        text: TextSpan(text: 'الجامعة', style: TextStyle(fontFamily: NoorFonts.body, fontSize: unit * 0.3, fontWeight: FontWeight.w700, color: Colors.white.withValues(alpha: a))),
        textDirection: TextDirection.rtl,
      )..layout();
      label.paint(canvas, Offset(base.center.dx - label.width / 2, base.bottom + 6));
    }

    // The sun climbs: from the ground, one hop per book.
    final climb = _seg(t, 0.33, 0.62);
    final startPt = Offset(xOf(left - unit * 0.7), ground - unit * 0.25);
    final path = [startPt, for (final s in stepTops) s.translate(0, -unit * 0.25)];
    Offset sun;
    if (t < 0.33) {
      final appear = _seg(t, 0.28, 0.33);
      sun = startPt.translate(0, (1 - appear) * unit);
    } else {
      final hops = path.length - 1;
      final f = climb * hops;
      final i = f.floor().clamp(0, hops - 1);
      final local = (f - i).clamp(0.0, 1.0);
      final a = path[i];
      final b = path[i + 1];
      final arc = math.sin(local * math.pi) * unit * 0.6;
      sun = Offset(a.dx + (b.dx - a.dx) * local, a.dy + (b.dy - a.dy) * local - arc);
    }
    if (t >= 0.28) {
      final r = unit * 0.24;
      canvas.drawCircle(sun, r * 2.4, Paint()..color = NoorColors.sun.withValues(alpha: 0.22));
      canvas.drawCircle(sun, r * 1.5, Paint()..color = NoorColors.sun.withValues(alpha: 0.30));
      canvas.drawCircle(sun, r, Paint()..color = NoorColors.sun);

      // Graduation cap drops onto the sun.
      final cap = _seg(t, 0.64, 0.72);
      if (cap > 0) {
        final cy = sun.dy - r * 1.05 - (1 - Curves.bounceOut.transform(cap)) * unit * 3;
        final board = Path()
          ..moveTo(sun.dx - r * 1.6, cy)
          ..lineTo(sun.dx, cy - r * 0.7)
          ..lineTo(sun.dx + r * 1.6, cy)
          ..lineTo(sun.dx, cy + r * 0.7)
          ..close();
        canvas.drawRect(Rect.fromCenter(center: Offset(sun.dx, cy + r * 0.45), width: r * 1.3, height: r * 0.6), Paint()..color = NoorColors.ink);
        canvas.drawPath(board, Paint()..color = NoorColors.ink);
        final tassel = Paint()
          ..color = NoorColors.sun
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(Offset(sun.dx, cy), Offset(sun.dx + r * 1.2, cy + r * 0.2), tassel);
        canvas.drawLine(Offset(sun.dx + r * 1.2, cy + r * 0.2), Offset(sun.dx + r * 1.2, cy + r * 1.0), tassel);
      }

      // Celebration sparks.
      final burst = _seg(t, 0.70, 0.82);
      if (burst > 0 && burst < 1) {
        const colors = [NoorColors.sun, NoorColors.mint, NoorColors.orange, Colors.white, NoorColors.red];
        for (var k = 0; k < 18; k++) {
          final ang = k / 18 * math.pi * 2;
          final dist = unit * (0.6 + 1.6 * burst);
          final p = sun + Offset(math.cos(ang), math.sin(ang)) * dist;
          canvas.drawCircle(p, 3.2 * (1 - burst) + 1, Paint()..color = colors[k % colors.length].withValues(alpha: 1 - burst));
        }
      }
    }
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.t != t;
}
