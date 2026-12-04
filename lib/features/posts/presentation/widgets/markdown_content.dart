import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/video_blocks.dart';
import 'youtube_card.dart';

// ============================================================
// 📝 MARKDOWN CONTENT
// ============================================================
/// Renders post body Markdown using the app's light/dark palette. A line
/// holding only a YouTube link is shown as a video card.
class MarkdownContent extends StatelessWidget {
  final String data;
  final bool selectable;

  const MarkdownContent({
    super.key,
    required this.data,
    this.selectable = true,
  });

  @override
  Widget build(BuildContext context) {
    final blocks = splitVideoBlocks(data);
    if (blocks.length == 1 && blocks.single is TextBlock) {
      return _markdown(context, data);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, block) in blocks.indexed) ...[
          if (i > 0) const SizedBox(height: 14),
          switch (block) {
            TextBlock(:final markdown) => _markdown(context, markdown),
            VideoBlock(:final videoId) => YouTubeCard(videoId: videoId),
          },
        ],
      ],
    );
  }

  Widget _markdown(BuildContext context, String data) {
    final body = TextStyle(
      fontSize: 16,
      height: 1.65,
      color: AppColors.slate900,
    );

    return MarkdownBody(
      data: data,
      selectable: selectable,
      softLineBreak: true,
      onTapLink: (text, href, title) {
        if (href == null || href.isEmpty) return;
        Clipboard.setData(ClipboardData(text: href));
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text('Link copied: $href')));
      },
      styleSheet: MarkdownStyleSheet(
        p: body,
        a: const TextStyle(
          color: AppColors.indigo,
          decoration: TextDecoration.underline,
        ),
        em: const TextStyle(fontStyle: FontStyle.italic),
        strong: const TextStyle(fontWeight: FontWeight.w700),
        del: const TextStyle(decoration: TextDecoration.lineThrough),
        h1: TextStyle(
          fontSize: 28,
          height: 1.25,
          fontWeight: FontWeight.w800,
          color: AppColors.slate900,
        ),
        h1Padding: const EdgeInsets.only(top: 14, bottom: 6),
        h2: TextStyle(
          fontSize: 22,
          height: 1.3,
          fontWeight: FontWeight.w700,
          color: AppColors.slate900,
        ),
        h2Padding: const EdgeInsets.only(top: 12, bottom: 4),
        h3: TextStyle(
          fontSize: 18,
          height: 1.35,
          fontWeight: FontWeight.w700,
          color: AppColors.slate900,
        ),
        h3Padding: const EdgeInsets.only(top: 10, bottom: 2),
        code: TextStyle(
          fontFamily: 'monospace',
          fontSize: 14,
          color: AppColors.slate900,
        ),
        codeblockPadding: const EdgeInsets.all(12),
        codeblockDecoration: BoxDecoration(
          color: AppColors.slate100,
          borderRadius: BorderRadius.circular(10),
        ),
        blockquote: TextStyle(
          fontSize: 16,
          height: 1.6,
          fontStyle: FontStyle.italic,
          color: AppColors.slate600,
        ),
        blockquotePadding: const EdgeInsets.only(left: 12, top: 4, bottom: 4),
        blockquoteDecoration: const BoxDecoration(
          border: Border(left: BorderSide(color: AppColors.indigo, width: 3)),
        ),
        listBullet: body,
        listBulletPadding: const EdgeInsets.only(right: 6),
        blockSpacing: 12,
        horizontalRuleDecoration: BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.slate200)),
        ),
      ),
    );
  }
}
