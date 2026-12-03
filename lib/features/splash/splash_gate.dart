import 'package:flutter/material.dart';

import '../../core/theme/theme_controller.dart';
import 'knock_splash.dart';
import 'pixel_splash.dart';

// ============================================================
// 🚪 SPLASH GATE — plays the splash over the app, then fades it out
// ============================================================
/// [child] is built underneath from the start, so the feed is already
/// loading while the owl knocks. The splash leaves as soon as [isReady]
/// returns true (checked whenever [readySignal] fires), but never before
/// [minDuration], so it doesn't just flash. Without a signal it plays to
/// the end.
class SplashGate extends StatefulWidget {
  final Widget child;
  final SplashStyle style;
  final Listenable? readySignal;
  final bool Function()? isReady;
  final Duration minDuration;
  const SplashGate({
    super.key,
    required this.child,
    this.style = SplashStyle.knock,
    this.readySignal,
    this.isReady,
    this.minDuration = const Duration(milliseconds: 900),
  });

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  bool _fading = false;
  bool _gone = false;
  bool _minPassed = false;

  @override
  void initState() {
    super.initState();
    widget.readySignal?.addListener(_check);
    Future.delayed(widget.minDuration, () {
      _minPassed = true;
      _check();
    });
  }

  @override
  void dispose() {
    widget.readySignal?.removeListener(_check);
    super.dispose();
  }

  void _check() {
    if (!mounted || _fading || !_minPassed) return;
    if (widget.isReady?.call() ?? false) _done();
  }

  void _done() {
    if (!mounted || _fading) return;
    widget.readySignal?.removeListener(_check);
    setState(() => _fading = true);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (!_gone)
          IgnorePointer(
            ignoring: _fading,
            child: AnimatedOpacity(
              opacity: _fading ? 0 : 1,
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOut,
              onEnd: () => setState(() => _gone = true),
              child: switch (widget.style) {
                SplashStyle.knock => KnockSplash(onDone: _done),
                SplashStyle.pixels => PixelSplash(onDone: _done),
              },
            ),
          ),
      ],
    );
  }
}
