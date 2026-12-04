// ============================================================
// 🎬 VIDEO BLOCKS — YouTube links on their own line become players
// ============================================================

/// A piece of a post body: either Markdown text or a YouTube video.
sealed class BodyBlock {
  const BodyBlock();
}

class TextBlock extends BodyBlock {
  final String markdown;
  const TextBlock(this.markdown);
}

class VideoBlock extends BodyBlock {
  final String videoId;
  final String url;
  const VideoBlock(this.videoId, this.url);
}

final _idPattern = RegExp(
  r'^(?:https?://)?(?:www\.|m\.)?'
  r'(?:youtube\.com/(?:watch\?(?:.*&)?v=|shorts/|embed/|live/)|youtu\.be/)'
  r'([A-Za-z0-9_-]{11})(?:[?&#].*)?$',
);
final _mdLink = RegExp(r'^\[[^\]]*\]\((.+)\)$');

/// The 11-character video id if [line] is only a YouTube link (bare URL,
/// `<url>` or `[text](url)`), otherwise null.
String? youTubeId(String line) {
  var s = line.trim();
  if (s.startsWith('<') && s.endsWith('>')) s = s.substring(1, s.length - 1);
  final md = _mdLink.firstMatch(s);
  if (md != null) s = md.group(1)!.trim();
  return _idPattern.firstMatch(s)?.group(1);
}

/// Splits [body] so each line holding only a YouTube link becomes a
/// [VideoBlock]. Links inside fenced code blocks are left alone.
List<BodyBlock> splitVideoBlocks(String body) {
  final blocks = <BodyBlock>[];
  final buffer = <String>[];
  var inFence = false;

  void flush() {
    final text = buffer.join('\n');
    if (text.trim().isNotEmpty) blocks.add(TextBlock(text));
    buffer.clear();
  }

  for (final line in body.split('\n')) {
    if (line.trimLeft().startsWith('```')) inFence = !inFence;
    final id = inFence ? null : youTubeId(line);
    if (id == null) {
      buffer.add(line);
    } else {
      flush();
      blocks.add(VideoBlock(id, line.trim()));
    }
  }
  flush();
  return blocks;
}
