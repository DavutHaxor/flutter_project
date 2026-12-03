import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'owl_mascot.dart';

// ============================================================
// 🦉 APP LOGO — Byte the owl on a paper tile + wordmark
// ============================================================
/// Same look as the launcher icon (tool/generate_icons_test.dart).
class AppLogoMark extends StatelessWidget {
  final double size;
  const AppLogoMark({super.key, this.size = 34});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFFF6F5F2), // paper, in both themes like the icon
        borderRadius: BorderRadius.circular(size * 0.3),
        boxShadow: [
          BoxShadow(
            color: AppColors.indigo.withValues(alpha: 0.28),
            blurRadius: size * 0.3,
            offset: Offset(0, size * 0.1),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: OwlImage(size: size * 0.86),
    );
  }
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
