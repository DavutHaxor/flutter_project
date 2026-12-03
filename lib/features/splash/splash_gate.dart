import 'package:flutter/material.dart';

import '../../core/theme/theme_controller.dart';
import 'knock_splash.dart';
import 'pixel_splash.dart';

// ============================================================
// 🚪 SPLASH GATE — plays the splash over the app, then fades it out
// ============================================================
/// [child] is built underneath from the start, so the feed is already
/// loading while the owl knocks.
class SplashGate extends StatefulWidget {
  final Widget child;
  final SplashStyle style;
  const SplashGate({
    super.key,
    required this.child,
    this.style = SplashStyle.knock,
  });

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  bool _fading = false;
  bool _gone = false;

  void _done() => setState(() => _fading = true);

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
