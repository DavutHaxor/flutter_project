import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:techblog/features/posts/domain/markdown_editing.dart';
import 'package:techblog/features/posts/domain/video_blocks.dart';

void main() {
  group('youTubeId', () {
    const id = 'dQw4w9WgXcQ';
    for (final url in [
      'https://www.youtube.com/watch?v=$id',
      'https://youtube.com/watch?feature=share&v=$id',
      'https://youtu.be/$id',
      'https://youtu.be/$id?t=42',
      'https://m.youtube.com/watch?v=$id&t=1s',
      'https://www.youtube.com/shorts/$id',
      'youtube.com/embed/$id',
      '<https://youtu.be/$id>',
      '[Watch this](https://youtu.be/$id)',
      '   https://youtu.be/$id   ',
    ]) {
      test(url, () => expect(youTubeId(url), id));
    }

    test('rejects text around the link and other sites', () {
      expect(youTubeId('see https://youtu.be/$id'), isNull);
      expect(youTubeId('https://vimeo.com/123456'), isNull);
      expect(youTubeId('https://youtu.be/short'), isNull);
    });
  });

  test('splitVideoBlocks keeps text around videos and skips code', () {
    final blocks = splitVideoBlocks(
      'Intro\n\nhttps://youtu.be/dQw4w9WgXcQ\n\nOutro\n'
      '```\nhttps://youtu.be/dQw4w9WgXcQ\n```',
    );
    expect(blocks, hasLength(3));
    expect((blocks[0] as TextBlock).markdown.trim(), 'Intro');
    expect((blocks[1] as VideoBlock).videoId, 'dQw4w9WgXcQ');
    expect((blocks[2] as TextBlock).markdown, contains('```'));
  });

  test('insertYouTube puts the link on its own line', () {
    final out = insertYouTube(
      const TextEditingValue(
        text: 'Hello',
        selection: TextSelection.collapsed(offset: 5),
      ),
    );
    expect(out.text, 'Hello\nhttps://youtu.be/VIDEO_ID\n');
    expect(
      out.text.substring(out.selection.start, out.selection.end),
      'VIDEO_ID',
    );
  });
}
