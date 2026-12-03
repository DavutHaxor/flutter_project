// Builds every owl asset from the hand-drawn source with Flutter's own image
// pipeline (no extra packages). Re-run after replacing the drawing:
//
//   flutter test tool/generate_icons_test.dart
//
// Input:  assets/branding/byte_source.jpg  (owl on plain paper background)
// Output: assets/branding/byte.png         (transparent, trimmed, 1024px)
//         android/.../mipmap-*/ic_launcher.png            (legacy icon)
//         android/.../mipmap-*/ic_launcher_foreground.png (adaptive icon)
//         assets/branding/app_icon_512.png                (Play Store)
import 'dart:collection';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _source = 'assets/branding/byte_source.jpg';
const _owlOut = 'assets/branding/byte.png';
const _res = 'android/app/src/main/res';

/// Icon tile color: AppColors.slate50 (warm paper), matching the drawing.
const _paper = Color(0xFFF6F5F2);

const _densities = {
  'mdpi': 1.0,
  'hdpi': 1.5,
  'xhdpi': 2.0,
  'xxhdpi': 3.0,
  'xxxhdpi': 4.0,
};

Future<ui.Image> _decode(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  return (await codec.getNextFrame()).image;
}

Future<ui.Image> _fromRgba(Uint8List rgba, int w, int h) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(rgba);
  final descriptor = ui.ImageDescriptor.raw(
    buffer,
    width: w,
    height: h,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  final codec = await descriptor.instantiateCodec();
  return (await codec.getNextFrame()).image;
}

Future<void> _writePng(
  String path,
  int px,
  void Function(Canvas canvas, double size) draw,
) async {
  final recorder = ui.PictureRecorder();
  draw(Canvas(recorder), px.toDouble());
  final image = await recorder.endRecording().toImage(px, px);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

/// Makes the paper background transparent: flood-fills from the image
/// border through pixels close to the paper color. The owl's dark outline
/// stops the fill, so light areas inside (belly) are kept. Pixels near the
/// threshold get partial alpha for smooth edges.
Uint8List _removeBackground(Uint8List rgba, int w, int h) {
  int idx(int x, int y) => (y * w + x) * 4;

  // Paper color = average of the four corners.
  var r = 0.0, g = 0.0, b = 0.0;
  for (final (x, y) in [(2, 2), (w - 3, 2), (2, h - 3), (w - 3, h - 3)]) {
    final i = idx(x, y);
    r += rgba[i] / 4;
    g += rgba[i + 1] / 4;
    b += rgba[i + 2] / 4;
  }
  double dist(int i) {
    final dr = rgba[i] - r, dg = rgba[i + 1] - g, db = rgba[i + 2] - b;
    return math.sqrt(dr * dr + dg * dg + db * db);
  }

  const solid = 18.0; // <= this: fully background
  const edge = 46.0; //  <= this: reachable, partially transparent
  final out = Uint8List.fromList(rgba);
  final seen = Uint8List(w * h);
  final queue = Queue<int>();
  void push(int x, int y) {
    final p = y * w + x;
    if (seen[p] == 1) return;
    seen[p] = 1;
    if (dist(p * 4) <= edge) queue.add(p);
  }

  for (var x = 0; x < w; x++) {
    push(x, 0);
    push(x, h - 1);
  }
  for (var y = 0; y < h; y++) {
    push(0, y);
    push(w - 1, y);
  }
  while (queue.isNotEmpty) {
    final p = queue.removeFirst();
    final x = p % w, y = p ~/ w;
    final d = dist(p * 4);
    out[p * 4 + 3] =
        d <= solid ? 0 : (255 * (d - solid) / (edge - solid)).round();
    if (x > 0) push(x - 1, y);
    if (x < w - 1) push(x + 1, y);
    if (y > 0) push(x, y - 1);
    if (y < h - 1) push(x, y + 1);
  }
  return out;
}

/// Keeps only the largest connected visible blob (the owl), clearing stray
/// specks of paper texture that would otherwise skew the crop.
void _keepLargestBlob(Uint8List rgba, int w, int h) {
  final label = Int32List(w * h);
  var best = 0, bestSize = 0, next = 0;
  final queue = Queue<int>();
  for (var start = 0; start < w * h; start++) {
    if (label[start] != 0 || rgba[start * 4 + 3] <= 24) continue;
    next++;
    var size = 0;
    label[start] = next;
    queue.add(start);
    while (queue.isNotEmpty) {
      final p = queue.removeFirst();
      size++;
      final x = p % w, y = p ~/ w;
      for (final (nx, ny) in [(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)]) {
        if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;
        final q = ny * w + nx;
        if (label[q] == 0 && rgba[q * 4 + 3] > 24) {
          label[q] = next;
          queue.add(q);
        }
      }
    }
    if (size > bestSize) {
      bestSize = size;
      best = next;
    }
  }
  for (var p = 0; p < w * h; p++) {
    if (label[p] != best) rgba[p * 4 + 3] = 0;
  }
}

/// Bounding box of pixels with visible alpha.
Rect _opaqueBounds(Uint8List rgba, int w, int h) {
  var minX = w, minY = h, maxX = 0, maxY = 0;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      if (rgba[(y * w + x) * 4 + 3] > 24) {
        minX = math.min(minX, x);
        maxX = math.max(maxX, x);
        minY = math.min(minY, y);
        maxY = math.max(maxY, y);
      }
    }
  }
  return Rect.fromLTRB(
      minX.toDouble(), minY.toDouble(), maxX + 1.0, maxY + 1.0);
}

/// Draws [owl] centered in a square of [size], using [fraction] of it.
void _drawOwl(Canvas canvas, ui.Image owl, double size, double fraction) {
  final box = size * fraction;
  final dst = Rect.fromCenter(
    center: Offset(size / 2, size / 2),
    width: box,
    height: box,
  );
  canvas.drawImageRect(
    owl,
    Rect.fromLTWH(0, 0, owl.width.toDouble(), owl.height.toDouble()),
    dst,
    Paint()..filterQuality = FilterQuality.high,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('generate owl assets and launcher icons', () async {
    final src = await _decode(File(_source).readAsBytesSync());
    final w = src.width, h = src.height;
    final raw = (await src.toByteData(format: ui.ImageByteFormat.rawRgba))!
        .buffer
        .asUint8List();

    final cut = _removeBackground(raw, w, h);
    _keepLargestBlob(cut, w, h);
    final cutImage = await _fromRgba(cut, w, h);

    // Trim to the owl and pad to a square with a small margin.
    final bounds = _opaqueBounds(cut, w, h);
    final side = math.max(bounds.width, bounds.height) * 1.04;
    final crop = Rect.fromCenter(
      center: bounds.center,
      width: side,
      height: side,
    );
    await _writePng(_owlOut, 1024, (c, s) {
      c.drawImageRect(
        cutImage,
        crop,
        Offset.zero & Size.square(s),
        Paint()..filterQuality = FilterQuality.high,
      );
    });
    final owl = await _decode(File(_owlOut).readAsBytesSync());

    void tile(Canvas c, double s) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Offset.zero & Size.square(s),
          Radius.circular(s * 0.22),
        ),
        Paint()..color = _paper,
      );
      _drawOwl(c, owl, s, 0.84);
    }

    for (final e in _densities.entries) {
      await _writePng(
        '$_res/mipmap-${e.key}/ic_launcher.png',
        (48 * e.value).round(),
        tile,
      );
      // Adaptive: 108dp canvas; keep the owl inside the 66dp safe circle.
      await _writePng(
        '$_res/mipmap-${e.key}/ic_launcher_foreground.png',
        (108 * e.value).round(),
        (c, s) => _drawOwl(c, owl, s, 0.64),
      );
    }
    await _writePng('assets/branding/app_icon_512.png', 512, tile);
  });
}
