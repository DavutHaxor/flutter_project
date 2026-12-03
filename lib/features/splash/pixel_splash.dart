import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/owl_mascot.dart';
import 'splash_effects.dart';

// ============================================================
// 👾 PIXEL SPLASH — the owl pecks the glass and crumbles into pixels
// ============================================================
/// Timeline (seconds):
///   0.00–0.45  owl drops in
///   0.70 / 1.05 / 1.40  beak pecks: lunge toward the glass, ripple, shake
///   1.40       last peck cracks the glass
///   1.50–1.65  owl turns into a 2D pixel grid
///   1.65–2.90  pixels fall with gravity and pile up on the floor
///   2.80–3.20  wordmark fades in, [onDone] at 3.6
/// The owl is sampled from byte.png at [_grid]×[_grid]; if decoding is not
/// done by the time it should crumble, the owl simply fades out.
class PixelSplash extends StatefulWidget {
  final VoidCallback onDone;
  const PixelSplash({super.key, required this.onDone});

  @override
  State<PixelSplash> createState() => _PixelSplashState();
}

class _PixelSplashState extends State<PixelSplash>
    with SingleTickerProviderStateMixin {
  static const _total = 3.6;
  static const _pecks = [0.70, 1.05, 1.40];
  static const _pixelate = 1.50;
  static const _fall = 1.65;
  static const _grid = 36;

  /// Beak tip in byte.png, as a fraction of the square.
  static const _beak = Offset(0.5, 0.49);

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (_total * 1000).round()),
  );
  List<_Pixel>? _pixels;
  int _felt = 0;
  bool _landedHaptic = false;
  bool _finished = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _sample();
    _c
      ..addListener(_haptics)
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) _finish();
      });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.of(context).disableAnimations;
    if (_reduceMotion) {
      if (!_finished) Future.delayed(const Duration(milliseconds: 700), _finish);
    } else if (!_c.isAnimating && !_c.isCompleted) {
      _c.forward();
    }
  }

  /// Reads byte.png at grid resolution; each opaque cell becomes a pixel.
  Future<void> _sample() async {
    try {
      final data = await rootBundle.load(byteAsset);
      final codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(),
        targetWidth: _grid,
        targetHeight: _grid,
      );
      final image = (await codec.getNextFrame()).image;
      final bytes =
          (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      image.dispose();
      final rnd = math.Random(42);
      final pixels = <_Pixel>[];
      for (var y = 0; y < _grid; y++) {
        for (var x = 0; x < _grid; x++) {
          final i = (y * _grid + x) * 4;
          final a = bytes.getUint8(i + 3);
          if (a < 110) continue;
          // Straight alpha in rawRgba; make cells opaque.
          pixels.add(_Pixel(
            gx: x,
            gy: y,
            color: Color.fromARGB(255, bytes.getUint8(i),
                bytes.getUint8(i + 1), bytes.getUint8(i + 2)),
            // Bottom rows let go first, so the owl crumbles upward.
            delay: (1 - y / _grid) * 0.38 + rnd.nextDouble() * 0.14,
            vx: (rnd.nextDouble() - 0.5) * 2.4 + (x / _grid - 0.5) * 1.6,
            vy: -rnd.nextDouble() * 0.9,
          ));
        }
      }
      if (mounted) setState(() => _pixels = pixels);
    } catch (_) {
      // No pixels: the owl just fades out at crumble time.
    }
  }

  void _haptics() {
    final t = _c.value * _total;
    while (_felt < _pecks.length && t >= _pecks[_felt]) {
      _felt++;
      _felt == _pecks.length
          ? HapticFeedback.mediumImpact()
          : HapticFeedback.lightImpact();
    }
    if (!_landedHaptic && t >= _fall + 0.55) {
      _landedHaptic = true;
      HapticFeedback.selectionClick();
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

  /// Forward lunge of the beak toward the glass, 0..1.
  static double _lunge(double t) {
    var v = 0.0;
    for (final k in _pecks) {
      // 0.16 s wind-up, hit at k, 0.12 s recoil.
      if (t >= k - 0.16 && t < k) {
        v = math.max(v, Curves.easeIn.transform(seg(t, k - 0.16, k)));
      } else if (t >= k && t < k + 0.12) {
        v = math.max(v, 1 - Curves.easeOut.transform(seg(t, k, k + 0.12)));
      }
    }
    return v;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _finish,
      child: Material(
        color: AppColors.slate50,
        child: LayoutBuilder(builder: (context, box) {
          final side =
              math.min(box.maxWidth, box.maxHeight) * 0.56; // owl square
          final topLeft = Offset(
              (box.maxWidth - side) / 2, box.maxHeight * 0.40 - side / 2);
          final beak = topLeft + Offset(_beak.dx * side, _beak.dy * side);
          final floor = box.maxHeight * 0.86;
          final owl = OwlImage(size: side);

          return AnimatedBuilder(
            animation: _c,
            child: owl,
            builder: (context, owl) {
              final t = _reduceMotion ? 1.0 : _c.value * _total;
              final arrive =
                  Curves.easeOutBack.transform(seg(t, 0.0, 0.45));
              final lunge = _lunge(t);
              final hasPixels = _pixels != null;
              // Image fades into the pixel grid while the grid fades in.
              final toPixels = seg(t, _pixelate, _fall);
              final imageOpacity = _reduceMotion
                  ? 1.0
                  : hasPixels
                      ? 1 - toPixels
                      : 1 - seg(t, _pixelate, _fall + 0.3);
              final word = _reduceMotion
                  ? 1.0
                  : Curves.easeOut.transform(seg(t, 2.8, 3.2));

              return Transform.translate(
                offset: _reduceMotion
                    ? Offset.zero
                    : shakeAt(t, _pecks, side * 0.018),
                child: Stack(children: [
                  if (imageOpacity > 0)
                    Positioned(
                      left: topLeft.dx,
                      top: topLeft.dy,
                      child: Opacity(
                        opacity: imageOpacity,
                        child: Transform(
                          // Lunge: grows toward the viewer around the beak,
                          // nodding down a little.
                          alignment: Alignment(
                              _beak.dx * 2 - 1, _beak.dy * 2 - 1),
                          transform: Matrix4.identity()
                            ..translateByDouble(
                                0, -(1 - arrive) * box.maxHeight * 0.5, 0, 1)
                            ..scaleByDouble(
                                (0.6 + 0.4 * arrive) * (1 + 0.22 * lunge),
                                (0.6 + 0.4 * arrive) * (1 + 0.22 * lunge),
                                1,
                                1)
                            ..rotateX(lunge * 0.35),
                          child: owl,
                        ),
                      ),
                    ),
                  if (hasPixels && !_reduceMotion && t >= _pixelate)
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _PixelPainter(
                          pixels: _pixels!,
                          t: t,
                          origin: topLeft,
                          cell: side / _grid,
                          floor: floor,
                          gridOpacity: toPixels,
                        ),
                      ),
                    ),
                  if (!_reduceMotion)
                    Positioned.fill(
                      child: CustomPaint(
                        painter: GlassPainter(
                          t: t,
                          impacts: _pecks,
                          point: beak,
                          maxRadius: side * 0.38,
                          ringColor: AppColors.indigo,
                          crackColor: AppColors.slate400,
                        ),
                      ),
                    ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: box.maxHeight * 0.66,
                    child: Opacity(
                      opacity: word,
                      child: Transform.translate(
                        offset: Offset(0, 12 * (1 - word)),
                        child: const Center(child: AppLogo(size: 40)),
                      ),
                    ),
                  ),
                ]),
              );
            },
          );
        }),
      ),
    );
  }
}

class _Pixel {
  final int gx, gy;
  final Color color;
  final double delay; // seconds after the fall starts
  final double vx, vy; // initial speed, in cells per 0.1 s
  _Pixel({
    required this.gx,
    required this.gy,
    required this.color,
    required this.delay,
    required this.vx,
    required this.vy,
  });
}

/// Draws the owl as cells; after [_PixelSplashState._fall] each cell drops
/// with gravity and lands on a per-column pile above [floor].
class _PixelPainter extends CustomPainter {
  final List<_Pixel> pixels;
  final double t;
  final Offset origin;
  final double cell;
  final double floor;
  final double gridOpacity;

  _PixelPainter({
    required this.pixels,
    required this.t,
    required this.origin,
    required this.cell,
    required this.floor,
    required this.gridOpacity,
  });

  static const _gravity = 5200.0; // px/s² at cell = 10 px

  @override
  void paint(Canvas canvas, Size size) {
    final g = _gravity * cell / 10;
    final paint = Paint()..isAntiAlias = false;
    final gap = cell > 4 ? 0.6 : 0.0; // thin seams make it read as pixels
    final rest = _cachedRest(size, g);
    for (var i = 0; i < pixels.length; i++) {
      final p = pixels[i];
      final start = origin + Offset(p.gx * cell, p.gy * cell);
      final fallT = t - _PixelSplashState._fall - p.delay;
      Offset pos;
      if (fallT <= 0) {
        pos = start;
      } else {
        final vx = p.vx * cell * 10, vy = p.vy * cell * 10;
        final target = rest[i];
        final x = start.dx + vx * fallT;
        final y = start.dy + vy * fallT + 0.5 * g * fallT * fallT;
        pos = y >= target.dy ? target : Offset(x, y);
      }
      paint.color = p.color.withValues(alpha: fallT > 0 ? 1 : gridOpacity);
      canvas.drawRect(
        Rect.fromLTWH(pos.dx, pos.dy, cell - gap, cell - gap),
        paint,
      );
    }
  }

  static final _cache = Expando<(Size, List<Offset>)>();

  /// Resting spots depend only on layout, so compute them once per size.
  List<Offset> _cachedRest(Size size, double g) {
    final hit = _cache[pixels];
    if (hit != null && hit.$1 == size) return hit.$2;
    final rest = _restingSpots(size, g);
    _cache[pixels] = (size, rest);
    return rest;
  }

  /// Where each pixel comes to rest: its landing x snapped to a column,
  /// stacked on whatever landed in that column before it.
  List<Offset> _restingSpots(Size size, double g) {
    final order = List.generate(pixels.length, (i) => i);
    final landAt = List<double>.filled(pixels.length, 0);
    final landX = List<double>.filled(pixels.length, 0);
    for (final i in order) {
      final p = pixels[i];
      final sy = origin.dy + p.gy * cell;
      final vy = p.vy * cell * 10;
      final d = floor - cell - sy;
      // Solve sy + vy·τ + ½gτ² = floor - cell for τ.
      final tau = (-vy + math.sqrt(vy * vy + 2 * g * d)) / g;
      landAt[i] = p.delay + tau;
      landX[i] = (origin.dx + p.gx * cell + p.vx * cell * 10 * tau)
          .clamp(0.0, size.width - cell);
    }
    order.sort((a, b) => landAt[a].compareTo(landAt[b]));
    final heights = <int, int>{};
    final out = List<Offset>.filled(pixels.length, Offset.zero);
    for (final i in order) {
      final col = (landX[i] / cell).round();
      final h = heights[col] ?? 0;
      heights[col] = h + 1;
      out[i] = Offset(col * cell, floor - cell * (h + 1));
    }
    return out;
  }

  @override
  bool shouldRepaint(_PixelPainter old) => old.t != t;
}
