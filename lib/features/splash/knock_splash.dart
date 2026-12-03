import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/owl_mascot.dart';
import 'splash_effects.dart';

// ============================================================
// 🦉 KNOCK SPLASH — the owl video knocks on the screen glass
// ============================================================
/// Plays `byte_knock.webp` (made with tool/video_to_webp.ps1 from the
/// Gemini clip, first 3.25 s) and layers code effects on it, synced to the
/// knock frames measured in the clip:
///   0.83 / 1.42 / 1.83 s  wing taps: ripple + shake + haptic tick
///   1.83 s                last tap cracks the glass
///   3.00 s                lands from its hop: soft haptic
///   3.00–3.40 s           wordmark fades in, then [onDone] at 3.9 s
/// The clock starts when the first video frame is on screen (at the latest
/// after 0.8 s), so slow decoding can't desync the effects. Tap to skip.
class KnockSplash extends StatefulWidget {
  final VoidCallback onDone;
  const KnockSplash({super.key, required this.onDone});

  static const asset = 'assets/branding/byte_knock.webp';

  @override
  State<KnockSplash> createState() => _KnockSplashState();
}

class _KnockSplashState extends State<KnockSplash>
    with SingleTickerProviderStateMixin {
  static const _total = 3.9; // seconds
  static const _knocks = [0.83, 1.42, 1.83];
  static const _landing = 3.0;

  /// Wing tip at the moment of a tap, as a fraction of the video square.
  static const _tapPoint = Offset(0.79, 0.46);

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (_total * 1000).round()),
  );
  int _felt = 0;
  bool _landed = false;
  bool _finished = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _c
      ..addListener(_haptics)
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) _finish();
      });
    // If the video can't be decoded (or is very slow), run the effects anyway.
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) _onFirstFrame();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.of(context).disableAnimations;
    if (_reduceMotion && !_finished && !_c.isAnimating) {
      Future.delayed(const Duration(milliseconds: 700), _finish);
    }
  }

  /// Starts the effect clock together with the first decoded video frame.
  void _onFirstFrame() {
    if (_reduceMotion || _c.isAnimating || _c.isCompleted) return;
    _c.forward();
  }

  void _haptics() {
    final t = _c.value * _total;
    while (_felt < _knocks.length && t >= _knocks[_felt]) {
      _felt++;
      _felt == _knocks.length
          ? HapticFeedback.mediumImpact()
          : HapticFeedback.lightImpact();
    }
    if (!_landed && t >= _landing) {
      _landed = true;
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

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _finish,
      child: Material(
        color: AppColors.slate50,
        child: LayoutBuilder(
          builder: (context, box) {
            final side = (box.maxWidth < box.maxHeight
                    ? box.maxWidth
                    : box.maxHeight) *
                0.78;
            final topLeft =
                Offset((box.maxWidth - side) / 2, box.maxHeight * 0.42 - side / 2);
            final tap = topLeft + Offset(_tapPoint.dx * side, _tapPoint.dy * side);

            final video = Image.asset(
              KnockSplash.asset,
              width: side,
              height: side,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => OwlImage(size: side * 0.8),
              frameBuilder: (context, child, frame, sync) {
                if (frame != null) {
                  WidgetsBinding.instance
                      .addPostFrameCallback((_) => _onFirstFrame());
                }
                return child;
              },
            );

            return AnimatedBuilder(
              animation: _c,
              child: video,
              builder: (context, video) {
                final t = _c.value * _total;
                final word = _reduceMotion
                    ? 1.0
                    : Curves.easeOut.transform(seg(t, 3.0, 3.4));
                return Transform.translate(
                  offset: _reduceMotion
                      ? Offset.zero
                      : shakeAt(t, _knocks, side * 0.012),
                  child: Stack(
                    children: [
                      Positioned(
                        left: topLeft.dx,
                        top: topLeft.dy,
                        child: video!,
                      ),
                      // Ripples + crack sit on the "glass" in front of it.
                      Positioned.fill(
                        child: CustomPaint(
                          painter: GlassPainter(
                            t: t,
                            impacts: _knocks,
                            point: tap,
                            maxRadius: side * 0.22,
                            ringColor: AppColors.indigo,
                            crackColor: AppColors.slate400,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        top: topLeft.dy + side * 0.95,
                        child: Opacity(
                          opacity: word,
                          child: Transform.translate(
                            offset: Offset(0, 12 * (1 - word)),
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
