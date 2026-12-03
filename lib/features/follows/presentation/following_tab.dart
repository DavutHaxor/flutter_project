import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/owl_mascot.dart';
import '../../../state/app_state.dart';
import '../../posts/models/favorite_author.dart';
import '../../posts/models/post.dart';
import '../../posts/presentation/author_profile_page.dart';
import '../../posts/presentation/widgets/post_card.dart';
import 'follow_button.dart';

// ============================================================
// 🔔 FOLLOWING TAB — YouTube "Subscriptions" for authors
// ============================================================
/// Row of followed authors on top (tap one to filter, "All" to reset,
/// long-press to unfollow) and the newest posts from them below.
class FollowingTab extends StatefulWidget {
  const FollowingTab({super.key});

  @override
  State<FollowingTab> createState() => _FollowingTabState();
}

class _FollowingTabState extends State<FollowingTab> {
  final Listenable _deps = Listenable.merge([
    appState.auth,
    appState.follows,
    appState.postsController,
  ]);

  /// Selected author filter; null = all followed authors.
  String? _selected;

  @override
  void initState() {
    super.initState();
    _deps.addListener(_refresh);
  }

  @override
  void dispose() {
    _deps.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  /// Posts by followed authors (or just [_selected]), newest first.
  static List<Post> feedFor(
      List<Post> posts, Set<String> following, String? selected) {
    final ids = selected == null ? following : {selected};
    return posts.where((p) => ids.contains(p.authorId)).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Widget build(BuildContext context) {
    final follows = appState.follows.following;
    // Drop a filter for an author who was just unfollowed.
    if (_selected != null && !appState.follows.isFollowing(_selected)) {
      _selected = null;
    }

    return Scaffold(
      backgroundColor: AppColors.slate50,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text('Following',
                  style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.slate900)),
            ),
            Expanded(
              child: !appState.auth.isLoggedIn
                  ? const Center(
                      child: OwlEmptyState(
                          'Sign in to follow authors and see their posts here.'))
                  : follows.isEmpty
                      ? const Center(
                          child: OwlEmptyState(
                              'Follow authors from their posts — their new posts will show up here.'))
                      : _content(follows),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(List<FavoriteAuthor> follows) {
    final feed = feedFor(appState.postsController.posts,
        appState.follows.followingIds, _selected);
    final selected = _selected == null
        ? null
        : follows.firstWhere((a) => a.id == _selected);

    return RefreshIndicator(
      onRefresh: appState.postsController.load,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 100),
        children: [
          SizedBox(
            height: 92,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: [
                _AuthorBubble(
                  label: 'All',
                  selected: _selected == null,
                  onTap: () => setState(() => _selected = null),
                ),
                for (final a in follows)
                  _AuthorBubble(
                    label: a.name,
                    selected: _selected == a.id,
                    onTap: () => setState(
                        () => _selected = _selected == a.id ? null : a.id),
                    onLongPress: () =>
                        unfollowWithConfirm(context, a.id, a.name),
                  ),
              ],
            ),
          ),
          if (selected != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextButton(
                      style: TextButton.styleFrom(
                          alignment: Alignment.centerLeft,
                          padding: EdgeInsets.zero),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AuthorProfilePage(
                              authorId: selected.id,
                              authorName: selected.name),
                        ),
                      ),
                      child: Text('${selected.name}  ›',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 16)),
                    ),
                  ),
                  FollowButton(
                      authorId: selected.id,
                      authorName: selected.name,
                      compact: true),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: feed.isEmpty
                ? Padding(
                    padding: const EdgeInsets.only(top: 40),
                    child: Text(
                      appState.postsController.loading
                          ? 'Loading…'
                          : 'No posts yet from ${selected?.name ?? 'the authors you follow'}.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.slate400),
                    ),
                  )
                : Column(
                    children: [for (final p in feed) PostListTile(post: p)],
                  ),
          ),
        ],
      ),
    );
  }
}

class _AuthorBubble extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  const _AuthorBubble({
    required this.label,
    required this.selected,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final initial = label.trim().isEmpty ? '?' : label.trim()[0].toUpperCase();
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        width: 68,
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 52,
              height: 52,
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? AppColors.indigo : Colors.transparent,
                  width: 2.5,
                ),
              ),
              child: CircleAvatar(
                backgroundColor: selected
                    ? AppColors.indigo
                    : AppColors.indigo.withValues(alpha: 0.12),
                child: label == 'All'
                    ? Icon(Icons.dynamic_feed_rounded,
                        size: 20,
                        color: selected ? Colors.white : AppColors.indigo)
                    : Text(initial,
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color:
                                selected ? Colors.white : AppColors.indigo)),
              ),
            ),
            const SizedBox(height: 4),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? AppColors.slate900 : AppColors.slate600)),
          ],
        ),
      ),
    );
  }
}
