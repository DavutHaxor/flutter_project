import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/image_cache.dart';
import '../../../state/app_state.dart';
import '../../categories/models/category.dart';
import '../../comments/presentation/comment_composer.dart';
import '../../comments/presentation/comments_section.dart';
import '../../comments/state/comments_controller.dart';
import '../models/post.dart';
import 'author_profile_page.dart';
import 'widgets/markdown_content.dart';
import 'write_post_page.dart';

// ============================================================
// 📖 POST READER PAGE — full screen
// ============================================================
class PostReaderPage extends StatefulWidget {
  final Post post;
  const PostReaderPage({super.key, required this.post});

  @override
  State<PostReaderPage> createState() => _PostReaderPageState();
}

class _PostReaderPageState extends State<PostReaderPage> {
  /// Only the state this screen renders. (Theme changes rebuild the whole
  /// tree from TechBlogApp, so the theme is not listed here.)
  final Listenable _deps = Listenable.merge([
    appState.auth,
    appState.postsController,
    appState.likes,
  ]);

  late final CommentsController _comments;

  @override
  void initState() {
    super.initState();
    _comments = CommentsController(postId: widget.post.id)..load();
    _deps.addListener(_refresh);
  }

  /// Resolve the live post so edits are reflected here immediately.
  Post get _post => appState.postsController.posts.firstWhere(
    (p) => p.id == widget.post.id,
    orElse: () => widget.post,
  );

  @override
  void dispose() {
    _comments.dispose();
    _deps.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  bool get _isOwner =>
      appState.auth.user?.id != null && appState.auth.user!.id == _post.authorId;

  /// Authors manage their own posts; admins can manage any post.
  bool get _canManage => _isOwner || appState.auth.isAdmin;

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete post?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await appState.deletePost(_post.id);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Delete failed: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final liked = appState.likes.likedIds.contains(_post.id);
    final cat = categories.firstWhere(
      (c) => c.id == _post.category,
      orElse: () => const Category('web', 'General', '📰'),
    );

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        foregroundColor: AppColors.slate900,
        actions: [
          if (_canManage) ...[
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => WritePostPage(post: _post)),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: _delete,
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                // hero image
                CachedNetworkImage(
                  imageUrl:
                      _post.imageUrl ??
                      'https://picsum.photos/seed/${_post.id}/1200/900',
                  height: 260,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  memCacheWidth: bannerCacheWidth(context),
                  maxWidthDiskCache: bannerCacheWidth(context),
                  fadeInDuration: const Duration(milliseconds: 150),
                  placeholder: (_, _) =>
                      Container(height: 260, color: AppColors.slate200),
                  errorWidget: (_, _, _) =>
                      Container(height: 260, color: AppColors.slate200),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // category pill
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.indigo.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${cat.emoji}  ${cat.name}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.indigo,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      // title
                      Text(
                        _post.title,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                          color: AppColors.slate900,
                        ),
                      ),
                      const SizedBox(height: 16),
                      // author row
                      Row(
                        children: [
                          GestureDetector(
                            onTap: _post.authorId == null
                                ? null
                                : () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => AuthorProfilePage(
                                        authorId: _post.authorId!,
                                        authorName: _post.authorName,
                                      ),
                                    ),
                                  ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(
                                    color: AppColors.indigo,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    _post.authorName.isNotEmpty
                                        ? _post.authorName[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _post.authorName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      DateFormat('MMM d, y')
                                          .format(_post.createdAt),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.slate400,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: Icon(
                              Icons.favorite,
                              color: liked ? Colors.red : AppColors.slate400,
                            ),
                            onPressed: () async {
                              if (!appState.auth.isLoggedIn) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Sign in to like posts'),
                                  ),
                                );
                                return;
                              }
                              await appState.likes.toggle(_post.id);
                            },
                          ),
                        ],
                      ),
                      const Divider(height: 32),
                      // body
                      MarkdownContent(data: _post.body),
                      const SizedBox(height: 28),
                      const Divider(height: 1),
                      const SizedBox(height: 20),
                      CommentsSection(post: _post, controller: _comments),
                    ],
                  ),
                ),
              ],
            ),
          ),
          CommentComposer(controller: _comments),
        ],
      ),
    );
  }
}
