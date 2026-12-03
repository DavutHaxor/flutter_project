import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

// ============================================================
// 🦉 BYTE — the robotic owl mascot (hand-drawn artwork)
// ============================================================
/// Transparent, square owl artwork. Regenerate it from the source drawing
/// with `flutter test tool/generate_icons_test.dart`.
const byteAsset = 'assets/branding/byte.png';

/// The owl image at [size]. Gently bobs when [animate] is true.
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
    final image = OwlImage(size: widget.size);
    if (!widget.animate) return image;
    return AnimatedBuilder(
      animation: _c,
      child: image,
      builder: (_, child) => Transform.translate(
        offset:
            Offset(0, math.sin(_c.value * 2 * math.pi) * widget.size * 0.025),
        child: child,
      ),
    );
  }
}

/// The bare owl artwork, square.
class OwlImage extends StatelessWidget {
  final double size;
  const OwlImage({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      byteAsset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      // Decode near display size instead of the full 1024px.
      cacheWidth: (size * MediaQuery.devicePixelRatioOf(context))
          .ceil()
          .clamp(1, 1024),
      semanticLabel: 'Byte the owl',
    );
  }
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
