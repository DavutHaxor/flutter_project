// Background removal shared by the icon generator and the video converter.
// Pure pixel code (RGBA bytes in, RGBA bytes out), no Flutter widgets.
import 'dart:collection';
import 'dart:math' as math;
import 'dart:typed_data';

/// Makes the paper background transparent: flood-fills from the image
/// border through pixels close to the paper color. The owl's dark outline
/// stops the fill, so light areas inside (belly) are kept. Pixels near the
/// threshold get partial alpha for smooth edges.
Uint8List removeBackground(
  Uint8List rgba,
  int w,
  int h, {
  double solid = 18,
  double edge = 46,
}) {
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

  // dist <= solid: fully background; <= edge: reachable, partly transparent.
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
void keepLargestBlob(Uint8List rgba, int w, int h) {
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

