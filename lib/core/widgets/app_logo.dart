import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

// ============================================================
// 🔷 APP LOGO — gradient tile with a "</>" mark + wordmark
// ============================================================
class AppLogoMark extends StatelessWidget {
  final double size;
  const AppLogoMark({super.key, this.size = 34});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppColors.brandGradient,
        borderRadius: BorderRadius.circular(size * 0.3),
        boxShadow: [
          BoxShadow(
            color: AppColors.indigo.withValues(alpha: 0.35),
            blurRadius: size * 0.35,
            offset: Offset(0, size * 0.12),
          ),
        ],
      ),
      child: CustomPaint(painter: _MarkPainter()),
    );
  }
}

class _MarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.09
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // "<"
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.36, w * 0.32)
        ..lineTo(w * 0.20, w * 0.50)
        ..lineTo(w * 0.36, w * 0.68),
      p,
    );
    // ">"
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.64, w * 0.32)
        ..lineTo(w * 0.80, w * 0.50)
        ..lineTo(w * 0.64, w * 0.68),
      p,
    );
    // "/" in coral accent
    canvas.drawLine(
      Offset(w * 0.56, w * 0.28),
      Offset(w * 0.44, w * 0.72),
      p..color = const Color(0xFFFFB199),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class AppLogo extends StatelessWidget {
  final double size;
  const AppLogo({super.key, this.size = 32});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppLogoMark(size: size),
        SizedBox(width: size * 0.32),
        Text.rich(
          TextSpan(
            style: TextStyle(
              fontSize: size * 0.66,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              color: AppColors.slate900,
            ),
            children: const [
              TextSpan(text: 'tech'),
              TextSpan(
                text: 'blog',
                style: TextStyle(color: AppColors.indigo),
              ),
              TextSpan(
                text: '.',
                style: TextStyle(color: AppColors.accent2),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
