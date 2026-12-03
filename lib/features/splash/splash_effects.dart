import 'dart:math' as math;

import 'package:flutter/material.dart';

// ============================================================
// ✨ SPLASH EFFECTS — shared by the splash variants
// ============================================================

/// 0..1 progress of [t] through [a]..[b], clamped.
double seg(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

/// Decaying wobble right after any of [impacts] (all in seconds).
Offset shakeAt(double t, List<double> impacts, double amp, {double last = 1.6}) {
  for (final k in impacts) {
    final d = t - k;
    if (d >= 0 && d < 0.18) {
      final decay = 1 - d / 0.18;
      final s = k == impacts.last ? last : 1.0;
      return Offset(
        math.sin(d * 160) * amp * decay * s,
        math.cos(d * 140) * amp * 0.5 * decay * s,
      );
    }
  }
  return Offset.zero;
}

/// Expanding rings at each impact and, optionally, a crack in the "glass"
/// after the last one. Times are in seconds.
class GlassPainter extends CustomPainter {
  final double t;
  final List<double> impacts;
  final Offset point;
  final double maxRadius;
  final Color ringColor;
  final Color crackColor;
  final bool crack;

  GlassPainter({
    required this.t,
    required this.impacts,
    required this.point,
    required this.maxRadius,
    required this.ringColor,
    required this.crackColor,
    this.crack = true,
  });

  static const _rippleLife = 0.42; // seconds

  @override
  void paint(Canvas canvas, Size size) {
    for (final k in impacts) {
      final d = t - k;
      if (d < 0 || d > _rippleLife) continue;
      final eased = Curves.easeOutCubic.transform(d / _rippleLife);
      for (final lag in [0.0, 0.35]) {
        final q = (eased - lag).clamp(0.0, 1.0) / (1 - lag);
        if (q <= 0) continue;
        canvas.drawCircle(
          point,
          maxRadius * q,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3 * (1 - q) + 0.5
            ..color = ringColor.withValues(alpha: 0.45 * (1 - q)),
        );
      }
    }

    if (!crack) return;
    final grow = seg(t, impacts.last, impacts.last + 0.15);
    if (grow <= 0) return;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 1.6
      ..color = crackColor.withValues(alpha: 0.75);
    final rnd = math.Random(7); // same crack every time
    const arms = 7;
    for (var i = 0; i < arms; i++) {
      final angle = i * 2 * math.pi / arms + rnd.nextDouble() * 0.5;
      final length = maxRadius * (0.55 + rnd.nextDouble() * 0.45) * grow;
      final path = Path()..moveTo(point.dx, point.dy);
      var pos = point;
      for (var s = 1; s <= 4; s++) {
        final jitter = (rnd.nextDouble() - 0.5) * 0.5;
        pos += Offset(math.cos(angle + jitter), math.sin(angle + jitter)) *
            (length / 4);
        path.lineTo(pos.dx, pos.dy);
      }
      canvas.drawPath(path, paint);
    }
    canvas.drawCircle(point, maxRadius * 0.09 * grow, paint);
  }

  @override
  bool shouldRepaint(GlassPainter old) => old.t != t;
}
