import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

// ============================================================
// 🦉 BYTE — the robotic owl mascot
// ============================================================
/// Painted robot owl. Blinks and gently bobs when [animate] is true.
class OwlMascot extends StatefulWidget {
  final double size;
  final bool animate;
  const OwlMascot({super.key, this.size = 96, this.animate = true});

  @override
  State<OwlMascot> createState() => _OwlMascotState();
}

class _OwlMascotState extends State<OwlMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _c.repeat();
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
      builder: (_, _) {
        final t = _c.value;
        // blink during a short window of each cycle
        final blink = t > 0.92 ? math.sin((t - 0.92) / 0.08 * math.pi) : 0.0;
        final bob = math.sin(t * 2 * math.pi) * widget.size * 0.025;
        return Transform.translate(
          offset: Offset(0, bob),
          child: CustomPaint(
            size: Size.square(widget.size),
            painter: _OwlPainter(blink: blink, dark: AppColors.dark),
          ),
        );
      },
    );
  }
}

class _OwlPainter extends CustomPainter {
  final double blink; // 0 = open, 1 = closed
  final bool dark;
  _OwlPainter({required this.blink, required this.dark});

  static const _metal = Color(0xFF7B6CFF);
  static const _metalDark = Color(0xFF5A48E0);
  static const _coral = Color(0xFFFF7A59);
  static const _glow = Color(0xFF7CF3FF);

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    Offset p(double x, double y) => Offset(x * w, y * w);
    final fill = Paint()..isAntiAlias = true;

    // antenna
    canvas.drawLine(p(.5, .14), p(.5, .05),
        Paint()
          ..color = _metalDark
          ..strokeWidth = w * .025
          ..strokeCap = StrokeCap.round);
    canvas.drawCircle(p(.5, .05), w * .035, fill..color = _coral);

    // ear tufts (triangles)
    for (final side in [-1.0, 1.0]) {
      final path = Path()
        ..moveTo(.5 * w + side * .18 * w, .22 * w)
        ..lineTo(.5 * w + side * .36 * w, .08 * w)
        ..lineTo(.5 * w + side * .34 * w, .30 * w)
        ..close();
      canvas.drawPath(path, fill..color = _metalDark);
    }

    // wings (behind body)
    for (final side in [-1.0, 1.0]) {
      final r = Rect.fromCenter(
          center: p(.5 + side * .33, .62), width: w * .18, height: w * .38);
      canvas.drawRRect(
          RRect.fromRectAndRadius(r, Radius.circular(w * .09)),
          fill..color = _metalDark);
    }

    // body
    final body = RRect.fromRectAndRadius(
        Rect.fromLTRB(.18 * w, .16 * w, .82 * w, .92 * w),
        Radius.circular(w * .26));
    canvas.drawRRect(
        body,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_metal, _metalDark],
          ).createShader(body.outerRect));

    // belly plate with rivets / "feathers"
    final belly = RRect.fromRectAndRadius(
        Rect.fromLTRB(.32 * w, .56 * w, .68 * w, .86 * w),
        Radius.circular(w * .14));
    canvas.drawRRect(belly,
        fill..color = Colors.white.withValues(alpha: dark ? .16 : .24));
    final chev = Paint()
      ..color = Colors.white.withValues(alpha: .7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .018
      ..strokeCap = StrokeCap.round;
    for (final y in [.64, .72, .80]) {
      canvas.drawPath(
          Path()
            ..moveTo(.42 * w, y * w)
            ..lineTo(.5 * w, (y + .035) * w)
            ..lineTo(.58 * w, y * w),
          chev);
    }

    // visor (face plate)
    final visor = RRect.fromRectAndRadius(
        Rect.fromLTRB(.24 * w, .24 * w, .76 * w, .52 * w),
        Radius.circular(w * .14));
    canvas.drawRRect(visor, fill..color = const Color(0xFF16151A));

    // eyes: glowing rings with pupils
    for (final x in [.375, .625]) {
      final c = p(x, .38);
      canvas.drawCircle(c, w * .095,
          Paint()
            ..color = _glow.withValues(alpha: .35)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * .03));
      canvas.drawCircle(c, w * .085, fill..color = _glow);
      canvas.drawCircle(c, w * .06, fill..color = const Color(0xFF16151A));
      final open = 1 - blink;
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.scale(1, math.max(open, 0.08));
      canvas.drawCircle(Offset.zero, w * .042, fill..color = _glow);
      canvas.drawCircle(Offset(w * .015, -w * .015), w * .013,
          fill..color = Colors.white);
      canvas.restore();
    }

    // beak
    canvas.drawPath(
        Path()
          ..moveTo(.46 * w, .47 * w)
          ..lineTo(.54 * w, .47 * w)
          ..lineTo(.5 * w, .56 * w)
          ..close(),
        fill..color = _coral);

    // bolts on the sides of the head
    for (final x in [.21, .79]) {
      canvas.drawCircle(p(x, .38), w * .025, fill..color = _coral);
    }

    // feet
    for (final x in [.40, .60]) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(center: p(x, .94), width: w * .12, height: w * .05),
              Radius.circular(w * .025)),
          fill..color = _coral);
    }
  }

  @override
  bool shouldRepaint(_OwlPainter old) => old.blink != blink || old.dark != dark;
}

/// Mascot + message, for empty states.
class OwlEmptyState extends StatelessWidget {
  final String message;
  const OwlEmptyState(this.message, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const OwlMascot(size: 120),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.slate400,
            ),
          ),
        ],
      ),
    );
  }
}
