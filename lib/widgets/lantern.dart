import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app/theme.dart';

/// The platform mascot: a small lantern with eyes and a smile.
///
/// [glow] goes from 0 (dim) to 1 (bright). Later it rises as the student
/// progresses or answers correctly. A soft breathing animation runs on top,
/// and stops when the device asks for reduced motion.
class Lantern extends StatefulWidget {
  const Lantern({super.key, this.size = 160, this.glow = 0.6});

  final double size;
  final double glow;

  @override
  State<Lantern> createState() => _LanternState();
}

class _LanternState extends State<Lantern> with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _breath.stop();
    } else if (!_breath.isAnimating) {
      _breath.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      label: 'فانوس منصة نور',
      image: true,
      child: AnimatedBuilder(
        animation: _breath,
        builder: (context, _) => CustomPaint(
          size: Size(widget.size, widget.size * 1.3),
          painter: _LanternPainter(
            glow: (widget.glow * (0.85 + 0.15 * _breath.value)).clamp(0.0, 1.0),
            handleColor: isDark ? NoorColors.cream : NoorColors.navy,
          ),
        ),
      ),
    );
  }
}

class _LanternPainter extends CustomPainter {
  _LanternPainter({required this.glow, required this.handleColor});

  final double glow;
  final Color handleColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w * 0.5, h * 0.52);

    // Halo of light around the lantern.
    final halo = Paint()
      ..shader = RadialGradient(
        colors: [
          NoorColors.lightYellow.withValues(alpha: 0.55 * glow),
          NoorColors.lightYellow.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: w * 0.75));
    canvas.drawCircle(center, w * 0.75, halo);

    // Handle.
    final handle = Paint()
      ..color = handleColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.035
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.14), width: w * 0.28, height: h * 0.14),
      math.pi,
      math.pi,
      false,
      handle,
    );

    // Cap and base.
    final orange = Paint()..color = NoorColors.warmOrange;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTRB(w * 0.30, h * 0.13, w * 0.70, h * 0.22), Radius.circular(w * 0.05)),
      orange,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTRB(w * 0.28, h * 0.81, w * 0.72, h * 0.89), Radius.circular(w * 0.05)),
      orange,
    );

    // Glass body, brighter in the middle.
    final bodyRect = Rect.fromLTRB(w * 0.22, h * 0.21, w * 0.78, h * 0.82);
    final body = Paint()
      ..shader = RadialGradient(
        colors: [
          Color.lerp(NoorColors.lightYellow, Colors.white, 0.55 * glow)!,
          NoorColors.lightYellow,
        ],
      ).createShader(bodyRect);
    canvas.drawRRect(RRect.fromRectAndRadius(bodyRect, Radius.circular(w * 0.16)), body);

    // Face.
    final ink = Paint()..color = NoorColors.navy;
    for (final x in [0.40, 0.60]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(w * x, h * 0.47), width: w * 0.065, height: w * 0.095),
        ink,
      );
    }
    final cheeks = Paint()..color = NoorColors.warmOrange.withValues(alpha: 0.45);
    canvas.drawCircle(Offset(w * 0.33, h * 0.555), w * 0.04, cheeks);
    canvas.drawCircle(Offset(w * 0.67, h * 0.555), w * 0.04, cheeks);
    final smile = Paint()
      ..color = NoorColors.navy
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.028
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.53), width: w * 0.2, height: w * 0.16),
      math.pi * 0.15,
      math.pi * 0.7,
      false,
      smile,
    );
  }

  @override
  bool shouldRepaint(_LanternPainter old) => old.glow != glow || old.handleColor != handleColor;
}
