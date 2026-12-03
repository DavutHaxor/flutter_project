import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:techblog/core/theme/theme_controller.dart';
import 'package:techblog/features/splash/knock_splash.dart';
import 'package:techblog/features/splash/pixel_splash.dart';
import 'package:techblog/features/splash/splash_gate.dart';

Widget _app(Widget child, {bool reduceMotion = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: child,
      ),
    );

void main() {
  group('KnockSplash (video)', () {
    testWidgets('runs the effects even if no video frame arrives',
        (tester) async {
      var done = 0;
      await tester.pumpWidget(_app(KnockSplash(onDone: () => done++)));
      // Fallback start at 0.8 s + 3.9 s of effects.
      for (var i = 0; i < 45; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(done, 0);
      await tester.pump(const Duration(milliseconds: 400));
      expect(done, 1);
    });

    testWidgets('tap skips, and finishing later does not fire again',
        (tester) async {
      var done = 0;
      await tester.pumpWidget(_app(KnockSplash(onDone: () => done++)));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byType(KnockSplash));
      expect(done, 1);
      await tester.pump(const Duration(seconds: 5));
      expect(done, 1);
    });

    testWidgets('reduced motion ends quickly', (tester) async {
      var done = 0;
      await tester.pumpWidget(
        _app(KnockSplash(onDone: () => done++), reduceMotion: true),
      );
      await tester.pump(const Duration(milliseconds: 900));
      expect(done, 1);
    });
  });

  group('PixelSplash', () {
    testWidgets('finishes after 3.6 s and survives every phase',
        (tester) async {
      var done = 0;
      await tester.pumpWidget(_app(PixelSplash(onDone: () => done++)));
      // Step through pecks, pixelation and the fall.
      for (var i = 0; i < 34; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(done, 0);
      await tester.pump(const Duration(milliseconds: 300));
      expect(done, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tap skips', (tester) async {
      var done = 0;
      await tester.pumpWidget(_app(PixelSplash(onDone: () => done++)));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byType(PixelSplash));
      expect(done, 1);
      await tester.pump(const Duration(seconds: 4));
      expect(done, 1);
    });

    testWidgets('reduced motion ends quickly', (tester) async {
      var done = 0;
      await tester.pumpWidget(
        _app(PixelSplash(onDone: () => done++), reduceMotion: true),
      );
      await tester.pump(const Duration(milliseconds: 800));
      expect(done, 1);
    });
  });

  testWidgets('gate shows the chosen splash, then removes it', (tester) async {
    await tester.pumpWidget(_app(
      const SplashGate(style: SplashStyle.pixels, child: Text('feed')),
    ));
    expect(find.text('feed'), findsOneWidget); // built underneath
    expect(find.byType(PixelSplash), findsOneWidget);
    expect(find.byType(KnockSplash), findsNothing);

    await tester.pump(const Duration(milliseconds: 3700));
    await tester.pumpAndSettle();
    expect(find.byType(PixelSplash), findsNothing);
  });

  testWidgets('gate defaults to the knock splash', (tester) async {
    await tester.pumpWidget(_app(const SplashGate(child: Text('feed'))));
    expect(find.byType(KnockSplash), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 4800));
    await tester.pumpAndSettle();
    expect(find.byType(KnockSplash), findsNothing);
  });

  testWidgets('gate leaves early once the app is ready', (tester) async {
    final ready = ValueNotifier(false);
    await tester.pumpWidget(_app(SplashGate(
      readySignal: ready,
      isReady: () => ready.value,
      child: const Text('feed'),
    )));
    await tester.pump(const Duration(milliseconds: 300));
    ready.value = true; // ready before the minimum: still showing
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(KnockSplash), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 400)); // past 0.9 s
    await tester.pumpAndSettle();
    expect(find.byType(KnockSplash), findsNothing);
  });

  testWidgets('gate waits for a slow app, up to the animation end',
      (tester) async {
    await tester.pumpWidget(_app(SplashGate(
      readySignal: ValueNotifier(false),
      isReady: () => false,
      child: const Text('feed'),
    )));
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(KnockSplash), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2800));
    await tester.pumpAndSettle();
    expect(find.byType(KnockSplash), findsNothing);
  });
}
