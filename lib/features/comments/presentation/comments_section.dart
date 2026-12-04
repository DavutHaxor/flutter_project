import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../state/app_state.dart';
import '../../posts/models/post.dart';
import '../models/comment.dart';
import '../state/comments_controller.dart';
import '../state/reactions_controller.dart';
import 'reaction_bar.dart';

// ============================================================
// 💬 COMMENTS SECTION
// ============================================================
/// Comment count, list, empty/loading/error states, and delete actions.
class CommentsSection extends StatelessWidget {
  final CommentsController controller;
  final Post post;

  /// Emoji reactions under each comment; hidden when null.
  final ReactionsController? reactions;

  const CommentsSection({
    super.key,
    required this.controller,
    required this.post,
    this.reactions,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(),
            const SizedBox(height: 12),
            if (controller.loading)
              _loading()
            else if (controller.loadError != null)
              _error()
            else if (controller.comments.isEmpty)
              _empty()
            else
              for (final comment in controller.topLevel) ...[
                _tile(context, comment),
                // Replies, indented under their comment.
                for (final reply in controller.repliesOf(comment.id))
                  Padding(
                    padding: const EdgeInsets.only(left: 44),
                    child: _tile(context, reply),
                  ),
              ],
          ],
        );
      },
    );
  }

  Widget _header() {
    return Row(
      children: [
        Text(
          'Comments',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.slate900,
          ),
        ),
        if (!controller.loading) ...[
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.slate100,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${controller.comments.length}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.slate600,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _loading() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }

  Widget _error() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Text(
            controller.loadError!,
            style: TextStyle(fontSize: 13, color: AppColors.slate400),
          ),
          TextButton.icon(
            onPressed: controller.load,
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }

  Widget _empty() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 22),
      child: Column(
        children: [
          Icon(Icons.chat_bubble_outline, size: 30, color: AppColors.slate400),
          const SizedBox(height: 8),
          Text(
            'No comments yet. Start the conversation.',
            style: TextStyle(fontSize: 13, color: AppColors.slate400),
          ),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, Comment comment) {
    final canDelete = _canDelete(comment);
    final small = comment.isReply;
    final name = comment.authorName.trim();
    final initial = name.isEmpty ? '?' : name[0].toUpperCase();

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: small ? 13 : 17,
            backgroundColor: AppColors.indigo.withValues(alpha: 0.12),
            child: Text(
              initial,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.indigo,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Text(
                      comment.authorName,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.slate900,
                      ),
                    ),
                    Text(
                      DateFormat('MMM d, y · h:mm a').format(comment.createdAt),
                      style: TextStyle(fontSize: 11, color: AppColors.slate400),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  comment.body,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: AppColors.slate900,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    if (reactions != null)
                      Flexible(
                        child: ReactionBar(
                          controller: reactions!,
                          commentId: comment.id,
                        ),
                      ),
                    const SizedBox(width: 4),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        foregroundColor: AppColors.slate600,
                        textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onPressed: () => _reply(context, comment),
                      icon: const Icon(Icons.reply_rounded, size: 16),
                      label: const Text('Reply'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (canDelete)
            IconButton(
              tooltip: 'Delete comment',
              visualDensity: VisualDensity.compact,
              iconSize: 18,
              onPressed: () => _delete(context, comment),
              icon: Icon(Icons.delete_outline, color: AppColors.slate400),
            ),
        ],
      ),
    );
  }

  void _reply(BuildContext context, Comment comment) {
    if (!appState.auth.isLoggedIn) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Sign in to reply.')));
      return;
    }
    controller.startReply(comment);
  }

  /// Comment author, post author, or admin — matches the RLS delete policy.
  bool _canDelete(Comment comment) {
    final userId = appState.auth.user?.id;
    if (userId == null) return false;
    return comment.authorId == userId ||
        appState.auth.isAdmin ||
        post.authorId == userId;
  }

  Future<void> _delete(BuildContext context, Comment comment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete comment?'),
        content: Text(
          controller.repliesOf(comment.id).isEmpty
              ? 'This cannot be undone.'
              : 'Its replies will be deleted too. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await controller.delete(comment.id);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete comment.')),
      );
    }
  }
}
