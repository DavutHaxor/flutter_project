import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/owl_mascot.dart';

// ============================================================
// 🦉 KNOCK SPLASH — Byte flies up and knocks on the screen glass
// ============================================================
/// Timeline (fractions of [_duration]):
///   0.00–0.22  owl flies in from afar
///   0.34/0.47/0.60  three knocks: lean in, impact ripple, screen shake,
///                   haptic tick; the third knock cracks the glass
///   0.66–0.74  happy blink
///   0.70–0.86  wordmark fades in
///   1.00       [onDone]
/// Tap anywhere to skip. Honors the system "remove animations" setting.
class KnockSplash extends StatefulWidget {
  final VoidCallback onDone;
  const KnockSplash({super.key, required this.onDone});

  @override
  State<KnockSplash> createState() => _KnockSplashState();
}

class _KnockSplashState extends State<KnockSplash>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 2600);
  static const _knocks = [0.34, 0.47, 0.60];
  static const _windUp = 0.06; // lean-in before impact
  static const _recoil = 0.05; // spring back after impact

  late final AnimationController _c =
      AnimationController(vsync: this, duration: _duration);
  int _knocksFelt = 0;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _c
      ..addListener(_haptics)
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) _finish();
      });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.isAnimating || _c.isCompleted) return;
    if (MediaQuery.of(context).disableAnimations) {
      // Reduced motion: show the final frame briefly, no shaking.
      _c.value = 0.9;
      Future.delayed(const Duration(milliseconds: 700), _finish);
    } else {
      _c.forward();
    }
  }

  void _haptics() {
    while (_knocksFelt < _knocks.length && _c.value >= _knocks[_knocksFelt]) {
      _knocksFelt++;
      _knocksFelt == _knocks.length
          ? HapticFeedback.mediumImpact()
          : HapticFeedback.lightImpact();
    }
  }

  void _finish() {
    if (_finished || !mounted) return;
    _finished = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  // ---- timeline helpers -------------------------------------------------

  static double _seg(double t, double a, double b) =>
      ((t - a) / (b - a)).clamp(0.0, 1.0);

  /// 0..1 lean-in amount: rises before each knock, drops right after.
  static double _lean(double t) {
    var m = 0.0;
    for (final k in _knocks) {
      if (t >= k - _windUp && t <= k) {
        m = math.max(m, Curves.easeIn.transform(_seg(t, k - _windUp, k)));
      } else if (t > k && t <= k + _recoil) {
        m = math.max(
            m, 1 - Curves.easeOutBack.transform(_seg(t, k, k + _recoil)));
      }
    }
    return m.clamp(0.0, 1.0);
  }

  /// Screen shake offset right after each impact (decaying wobble).
  static Offset _shake(double t, double amp) {
    for (final k in _knocks) {
      final d = t - k;
      if (d >= 0 && d < 0.07) {
        final decay = 1 - d / 0.07;
        final strength = k == _knocks.last ? 1.6 : 1.0;
        return Offset(
          math.sin(d * 420) * amp * decay * strength,
          math.cos(d * 360) * amp * 0.5 * decay * strength,
        );
      }
    }
    return Offset.zero;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _finish,
      // Material (not ColoredBox) so the wordmark gets the app's text style
      // instead of the debug "missing Material" yellow underline.
      child: Material(
        color: AppColors.slate50,
        child: LayoutBuilder(
          builder: (context, box) {
            final owlSize = math.min(box.maxWidth, box.maxHeight) * 0.42;
            final center = Offset(box.maxWidth / 2, box.maxHeight * 0.44);
            // The beak touches the glass at the peak of each lean-in.
            final impact = center + Offset(0, owlSize * 0.03);

            return AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final t = _c.value;
                final approach =
                    Curves.easeOutBack.transform(_seg(t, 0, 0.22));
                final lean = _lean(t);
                final scale = (0.35 + 0.65 * approach) * (1 + 0.18 * lean);
                final blink = t > 0.66 && t < 0.74
                    ? math.sin(_seg(t, 0.66, 0.74) * math.pi)
                    : lean * 0.35; // squints a little while knocking
                final wordmark = Curves.easeOut.transform(_seg(t, 0.70, 0.86));

                return Transform.translate(
                  offset: _shake(t, owlSize * 0.03),
                  child: Stack(
                    children: [
                      // the owl
                      Positioned(
                        left: center.dx - owlSize / 2,
                        top: center.dy - owlSize / 2,
                        child: Opacity(
                          opacity: _seg(t, 0, 0.12),
                          child: Transform.scale(
                            scale: scale,
                            // Squash while leaning in and on the happy
                            // hop (stands in for a blink until the
                            // eyes-closed frame exists).
                            child: Transform.scale(
                              scaleX: 1 + 0.04 * blink,
                              scaleY: 1 - 0.08 * blink,
                              alignment: Alignment.bottomCenter,
                              child: OwlImage(size: owlSize),
                            ),
                          ),
                        ),
                      ),
                      // impact ripples + crack, on the "glass" in front of the owl
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _GlassPainter(
                            t: t,
                            knocks: _knocks,
                            impact: impact,
                            maxRadius: owlSize * 0.55,
                            color: AppColors.indigo,
                            crackColor: AppColors.slate400,
                          ),
                        ),
                      ),
                      // wordmark
                      Positioned(
                        left: 0,
                        right: 0,
                        top: center.dy + owlSize * 0.62,
                        child: Opacity(
                          opacity: wordmark,
                          child: Transform.translate(
                            offset: Offset(0, 12 * (1 - wordmark)),
                            child: const Center(child: AppLogo(size: 40)),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// Expanding rings at each impact, and a crack after the final knock.
class _GlassPainter extends CustomPainter {
  final double t;
  final List<double> knocks;
  final Offset impact;
  final double maxRadius;
  final Color color;
  final Color crackColor;

  _GlassPainter({
    required this.t,
    required this.knocks,
    required this.impact,
    required this.maxRadius,
    required this.color,
    required this.crackColor,
  });

  static const _rippleLife = 0.16;

  @override
  void paint(Canvas canvas, Size size) {
    for (final k in knocks) {
      final d = t - k;
      if (d < 0 || d > _rippleLife) continue;
      final p = d / _rippleLife;
      final eased = Curves.easeOutCubic.transform(p);
      for (final lag in [0.0, 0.35]) {
        final q = (eased - lag).clamp(0.0, 1.0) / (1 - lag);
        if (q <= 0) continue;
        canvas.drawCircle(
          impact,
          maxRadius * q,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3 * (1 - q) + 0.5
            ..color = color.withValues(alpha: 0.45 * (1 - q)),
        );
      }
    }

    // Crack grows right after the last knock, then stays.
    final crack = ((t - knocks.last) / 0.06).clamp(0.0, 1.0);
    if (crack <= 0) return;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 1.6
      ..color = crackColor.withValues(alpha: 0.75);
    final rnd = math.Random(7); // deterministic shape
    const arms = 7;
    for (var i = 0; i < arms; i++) {
      final angle = i * 2 * math.pi / arms + rnd.nextDouble() * 0.5;
      final length = maxRadius * (0.55 + rnd.nextDouble() * 0.45) * crack;
      final path = Path()..moveTo(impact.dx, impact.dy);
      var pos = impact;
      const steps = 4;
      for (var s = 1; s <= steps; s++) {
        final jitter = (rnd.nextDouble() - 0.5) * 0.5;
        final dir = Offset(math.cos(angle + jitter), math.sin(angle + jitter));
        pos += dir * (length / steps);
        path.lineTo(pos.dx, pos.dy);
      }
      canvas.drawPath(path, paint);
    }
    // small shattered ring at the point of impact
    canvas.drawCircle(impact, maxRadius * 0.09 * crack, paint);
  }

  @override
  bool shouldRepaint(_GlassPainter old) => old.t != t;
}
