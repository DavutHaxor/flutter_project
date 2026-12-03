import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../state/app_state.dart';
import '../data/post_repository.dart';
import '../models/post.dart';
import 'widgets/post_card.dart';

// ============================================================
// 👤 AUTHOR PROFILE PAGE
// ============================================================
class AuthorProfilePage extends StatefulWidget {
  final String authorId;
  final String authorName;
  const AuthorProfilePage({
    super.key,
    required this.authorId,
    required this.authorName,
  });

  @override
  State<AuthorProfilePage> createState() => _AuthorProfilePageState();
}

class _AuthorProfilePageState extends State<AuthorProfilePage> {
  /// Only the state this screen renders. (Theme changes rebuild the whole
  /// tree from TechBlogApp, so the theme is not listed here.)
  final Listenable _deps = Listenable.merge([
    appState.auth,
    appState.favorites,
  ]);

  final _posts = const PostRepository();
  List<Post> _authorPosts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _deps.addListener(_refresh);
    _load();
  }

  @override
  void dispose() {
    _deps.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _authorPosts = await _posts.fetchPostsByAuthor(widget.authorId);
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _toggleFavorite() async {
    if (!appState.auth.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to favourite authors')),
      );
      return;
    }
    await appState.favorites.toggle(
      authorId: widget.authorId,
      authorName: widget.authorName,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isFavorite = appState.favorites.isFavorite(widget.authorId);
    final isSelf = appState.auth.user?.id == widget.authorId;

    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        foregroundColor: AppColors.slate900,
        title: const Text('Author'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // header
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.indigo,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          widget.authorName.isNotEmpty
                              ? widget.authorName[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.authorName,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_authorPosts.length} post${_authorPosts.length == 1 ? "" : "s"}',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.slate400,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!isSelf)
                        Material(
                          color: isFavorite
                              ? Colors.red.withValues(alpha: 0.08)
                              : AppColors.slate100,
                          shape: const CircleBorder(),
                          child: IconButton(
                            tooltip: isFavorite
                                ? 'Remove from favourite authors'
                                : 'Add to favourite authors',
                            onPressed: _toggleFavorite,
                            icon: Icon(
                              isFavorite
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              color: isFavorite
                                  ? Colors.red
                                  : AppColors.slate600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text('Posts',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                if (_authorPosts.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 30),
                    child: Center(
                      child: Text('No posts yet.',
                          style: TextStyle(color: AppColors.slate400)),
                    ),
                  )
                else
                  ..._authorPosts.map((p) => PostListTile(post: p)),
              ],
            ),
    );
  }
}
