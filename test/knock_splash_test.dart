import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:techblog/features/splash/knock_splash.dart';
import 'package:techblog/features/splash/splash_gate.dart';

Widget _app(Widget child, {bool reduceMotion = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: child,
      ),
    );

void main() {
  testWidgets('finishes after the knock animation', (tester) async {
    var done = 0;
    await tester.pumpWidget(_app(KnockSplash(onDone: () => done++)));

    await tester.pump(const Duration(milliseconds: 1500));
    expect(done, 0);
    await tester.pump(const Duration(milliseconds: 1200));
    expect(done, 1);
  });

  testWidgets('tap skips the splash', (tester) async {
    var done = 0;
    await tester.pumpWidget(_app(KnockSplash(onDone: () => done++)));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.byType(KnockSplash));
    expect(done, 1);

    // Finishing later must not fire again.
    await tester.pump(const Duration(seconds: 3));
    expect(done, 1);
  });

  testWidgets('reduced motion ends quickly', (tester) async {
    var done = 0;
    await tester.pumpWidget(
      _app(KnockSplash(onDone: () => done++), reduceMotion: true),
    );
    await tester.pump(const Duration(milliseconds: 800));
    expect(done, 1);
  });

  testWidgets('gate reveals the app and removes the splash', (tester) async {
    await tester.pumpWidget(_app(const SplashGate(child: Text('feed'))));
    expect(find.text('feed'), findsOneWidget); // built underneath
    expect(find.byType(KnockSplash), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 2700));
    await tester.pumpAndSettle();
    expect(find.byType(KnockSplash), findsNothing);
  });
}
