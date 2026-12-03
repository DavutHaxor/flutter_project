import 'package:flutter/material.dart';

import 'knock_splash.dart';

// ============================================================
// 🚪 SPLASH GATE — plays the splash over the app, then fades it out
// ============================================================
/// [child] is built underneath from the start, so the feed is already
/// loading while the owl knocks.
class SplashGate extends StatefulWidget {
  final Widget child;
  const SplashGate({super.key, required this.child});

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  bool _fading = false;
  bool _gone = false;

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
              child: KnockSplash(
                onDone: () => setState(() => _fading = true),
              ),
            ),
          ),
      ],
    );
  }
}
