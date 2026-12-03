// Removes the plain background from every PNG frame in IN_DIR and writes
// transparent PNGs with the same names to OUT_DIR. Driven by
// tool/video_to_webp.ps1; can also be run by hand:
//
//   $env:IN_DIR='frames'; $env:OUT_DIR='cut'; flutter test tool/cutout_frames_test.dart
//
// Optional: SOLID / EDGE thresholds (see removeBackground); raise them a
// little for noisy, heavily compressed videos.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

import 'owl_cutout.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('cut out frames', () async {
    final env = Platform.environment;
    final inDir = Directory(env['IN_DIR']!);
    final outDir = Directory(env['OUT_DIR']!)..createSync(recursive: true);
    final solid = double.tryParse(env['SOLID'] ?? '') ?? 18;
    final edge = double.tryParse(env['EDGE'] ?? '') ?? 46;

    final frames = inDir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.toLowerCase().endsWith('.png'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    expect(frames, isNotEmpty, reason: 'no PNG frames in ${inDir.path}');

    for (final f in frames) {
      final codec = await ui.instantiateImageCodec(f.readAsBytesSync());
      final img = (await codec.getNextFrame()).image;
      final w = img.width, h = img.height;
      final raw = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!
          .buffer
          .asUint8List();

      final cut = removeBackground(raw, w, h, solid: solid, edge: edge);
      keepLargestBlob(cut, w, h);

      final buffer = await ui.ImmutableBuffer.fromUint8List(cut);
      final out = await (await ui.ImageDescriptor.raw(
        buffer,
        width: w,
        height: h,
        pixelFormat: ui.PixelFormat.rgba8888,
      ).instantiateCodec())
          .getNextFrame();
      final png = await out.image.toByteData(format: ui.ImageByteFormat.png);
      File('${outDir.path}/${f.uri.pathSegments.last}')
          .writeAsBytesSync(png!.buffer.asUint8List());
    }
    // ignore: avoid_print
    print('cut ${frames.length} frames -> ${outDir.path}');
  });
}
