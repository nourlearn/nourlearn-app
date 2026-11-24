import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app/theme.dart';
import 'motion.dart';

/// Thin progress bar that fills from the start side (right in Arabic).
class NoorProgressBar extends StatelessWidget {
  const NoorProgressBar({super.key, required this.value, this.height = 5});

  final double value;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      value: '${(value * 100).round()}٪',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: SizedBox(
          height: height,
          child: Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: NoorPalette.of(context).border)),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
                duration: reduceMotion(context) ? Duration.zero : const Duration(milliseconds: 1100),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => FractionallySizedBox(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: v,
                  child: ColoredBox(color: scheme.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Circular progress with the percentage in the middle.
class ProgressRing extends StatelessWidget {
  const ProgressRing({super.key, required this.value, this.size = 64});

  final double value;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final percent = (value.clamp(0.0, 1.0) * 100).round();
    return Semantics(
      label: 'التقدّم',
      value: '$percent٪',
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
        duration: reduceMotion(context) ? Duration.zero : const Duration(milliseconds: 1400),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _RingPainter(value: v, track: NoorPalette.of(context).border, fill: scheme.primary),
            child: Center(
              child: Text('${(v * 100).round()}٪', style: TextStyle(fontSize: size * 0.22, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.value, required this.track, required this.fill});

  final double value;
  final Color track;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.1;
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final arc = rect.deflate(stroke / 2);
    canvas.drawArc(arc, 0, 2 * math.pi, false, paint..color = track);
    if (value > 0) canvas.drawArc(arc, -math.pi / 2, 2 * math.pi * value, false, paint..color = fill);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.track != track || old.fill != fill;
}
