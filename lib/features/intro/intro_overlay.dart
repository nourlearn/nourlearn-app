import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/motion.dart';

/// The opening (guide v1.8), about three seconds on every launch:
/// a closed book drops in and opens, light pours out of its pages and the
/// sun rises from it, then the sun settles as the dot of «ن» and the name
/// appears. «تخطّي» ends it at any moment.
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

  static const length = Duration(milliseconds: 3300);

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
    if (_c.value < 0.9) _c.animateTo(1, duration: const Duration(milliseconds: 300));
  }

  static double _seg(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        final logo = _seg(t, 0.62, 0.80);
        final name = _seg(t, 0.72, 0.88);
        return Opacity(
          opacity: 1 - _seg(t, 0.92, 1),
          child: Material(
            type: MaterialType.transparency,
            child: DecoratedBox(
              decoration: const BoxDecoration(gradient: NoorColors.splashGradient),
              child: Stack(
                children: [
                  Positioned.fill(child: CustomPaint(painter: _BookPainter(t))),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Opacity(
                          opacity: logo,
                          child: Transform.scale(scale: 0.5 + 0.5 * Curves.elasticOut.transform(logo), child: const NoorLogo(size: 120, glow: true)),
                        ),
                        const SizedBox(height: 22),
                        Opacity(
                          opacity: name,
                          child: Transform.translate(
                            offset: Offset(0, 16 * (1 - Curves.easeOutCubic.transform(name))),
                            child: Column(
                              children: [
                                const Text('منصة نون', style: TextStyle(fontSize: 36, fontWeight: FontWeight.w700, color: Colors.white)),
                                const SizedBox(height: 6),
                                Text('أستاذك معك، في أي ساعة', style: TextStyle(fontSize: 18, color: Colors.white.withValues(alpha: 0.88))),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  PositionedDirectional(
                    top: MediaQuery.paddingOf(context).top + 12,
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
        );
      },
    );
  }
}

/// The book, its light and the rising sun. Fades away as the logo arrives.
class _BookPainter extends CustomPainter {
  _BookPainter(this.t);

  final double t;

  static double _seg(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final unit = math.min(size.width, size.height) / 6;
    final fade = 1 - _seg(t, 0.60, 0.74);
    if (fade <= 0) return;

    // 1. The book drops in (0–0.18) and opens (0.18–0.40).
    final drop = Curves.easeOutBack.transform(_seg(t, 0.0, 0.18));
    final open = Curves.easeInOutCubic.transform(_seg(t, 0.18, 0.40));
    final bookY = c.dy + unit * 0.9 + (1 - drop) * -unit * 3;
    final pageW = unit * 1.25;
    final pageH = unit * 1.6;
    final spine = Offset(c.dx, bookY);

    // 2. Light pours out (0.30–0.60) and the sun rises (0.36–0.62).
    final light = _seg(t, 0.30, 0.55);
    final rise = Curves.easeOutCubic.transform(_seg(t, 0.36, 0.62));
    final sun = Offset(c.dx, bookY - pageH * 0.35 - rise * (bookY - pageH * 0.35 - (c.dy - unit * 1.05)));

    if (light > 0) {
      final rays = Paint()..color = NoorColors.sun.withValues(alpha: 0.16 * light * fade);
      for (var k = 0; k < 9; k++) {
        final a = -math.pi / 2 + (k - 4) * 0.22 + math.sin(t * 6 + k) * 0.02;
        final len = unit * (2.2 + 0.6 * (k.isEven ? 1 : 0)) * light;
        final p = Path()
          ..moveTo(spine.dx, spine.dy - pageH * 0.4)
          ..lineTo(spine.dx + math.cos(a - 0.05) * len, spine.dy - pageH * 0.4 + math.sin(a - 0.05) * len)
          ..lineTo(spine.dx + math.cos(a + 0.05) * len, spine.dy - pageH * 0.4 + math.sin(a + 0.05) * len)
          ..close();
        canvas.drawPath(p, rays);
      }
    }

    // Pages: each half narrows toward the spine as if seen at an angle.
    final cover = Paint()..color = NoorColors.blue.withValues(alpha: fade);
    final coverDark = Paint()..color = const Color(0xFF1E3FD0).withValues(alpha: fade);
    final paper = Paint()..color = Colors.white.withValues(alpha: fade);
    final line = Paint()
      ..color = NoorColors.blue.withValues(alpha: 0.18 * fade)
      ..strokeWidth = 2;

    void half(double dir) {
      // dir = -1 left, +1 right. Closed: both halves stack on the right.
      final w = pageW * (dir > 0 ? 1 : open);
      if (w < 1) return;
      final x0 = spine.dx;
      final x1 = spine.dx + dir * w;
      final tilt = pageH * 0.08 * open;
      final coverPath = Path()
        ..moveTo(x0, spine.dy - pageH * 0.5)
        ..lineTo(x1, spine.dy - pageH * 0.5 + tilt)
        ..lineTo(x1, spine.dy + pageH * 0.5 + tilt)
        ..lineTo(x0, spine.dy + pageH * 0.5)
        ..close();
      canvas.drawPath(coverPath.shift(const Offset(0, 6)), Paint()..color = Colors.black.withValues(alpha: 0.18 * fade));
      canvas.drawPath(coverPath, dir > 0 ? cover : coverDark);
      if (open > 0.05) {
        final inset = 6.0;
        final pagePath = Path()
          ..moveTo(x0, spine.dy - pageH * 0.5 + inset)
          ..lineTo(x1 - dir * inset, spine.dy - pageH * 0.5 + tilt + inset)
          ..lineTo(x1 - dir * inset, spine.dy + pageH * 0.5 + tilt - inset)
          ..lineTo(x0, spine.dy + pageH * 0.5 - inset)
          ..close();
        canvas.drawPath(pagePath, paper);
        for (var k = 1; k <= 5; k++) {
          final y = spine.dy - pageH * 0.5 + pageH * k / 6.5;
          canvas.drawLine(Offset(x0 + dir * 10, y + tilt * 0.5), Offset(x1 - dir * 14, y + tilt * 0.9), line);
        }
      }
    }

    half(-1);
    half(1);
    // The front cover swinging open over the left half.
    if (open < 1) {
      final w = pageW * (1 - 2 * open);
      final x1 = spine.dx + w;
      final p = Path()
        ..moveTo(spine.dx, spine.dy - pageH * 0.5)
        ..lineTo(x1, spine.dy - pageH * 0.5)
        ..lineTo(x1, spine.dy + pageH * 0.5)
        ..lineTo(spine.dx, spine.dy + pageH * 0.5)
        ..close();
      canvas.drawPath(p, open < 0.5 ? cover : coverDark);
      if (open < 0.5) {
        // A sun stamped on the closed cover.
        canvas.drawCircle(Offset(spine.dx + w * 0.5, spine.dy - pageH * 0.12), unit * 0.16 * (1 - open * 2), Paint()..color = NoorColors.sun.withValues(alpha: fade));
      }
    }

    // The sun leaves the pages and rises.
    if (rise > 0) {
      final r = unit * (0.18 + 0.1 * rise);
      canvas.drawCircle(sun, r * 3, Paint()..color = NoorColors.sun.withValues(alpha: 0.12 * fade));
      canvas.drawCircle(sun, r * 1.8, Paint()..color = NoorColors.sun.withValues(alpha: 0.25 * fade));
      canvas.drawCircle(sun, r, Paint()..color = NoorColors.sun.withValues(alpha: fade));
    }

    // Sparks around the sun as it arrives.
    final burst = _seg(t, 0.50, 0.70);
    if (burst > 0 && burst < 1) {
      const colors = [NoorColors.sun, Colors.white, NoorColors.mint, NoorColors.orange];
      for (var k = 0; k < 14; k++) {
        final a = k / 14 * math.pi * 2;
        final d = unit * (0.4 + 1.2 * burst);
        canvas.drawCircle(sun + Offset(math.cos(a), math.sin(a)) * d, 3.0 * (1 - burst) + 0.8, Paint()..color = colors[k % 4].withValues(alpha: 1 - burst));
      }
    }
  }

  @override
  bool shouldRepaint(_BookPainter old) => old.t != t;
}
