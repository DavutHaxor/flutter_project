import '../../categories/models/category.dart';
import '../models/post.dart';

// ============================================================
// 🔎 POST SEARCH
// ============================================================
/// Filters [posts] by title, body, author name, category id or category name.
/// Matching is case-insensitive. An empty query returns no results.
List<Post> searchPosts(List<Post> posts, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return const [];

  return posts.where((post) {
    final category = categories.firstWhere(
      (c) => c.id == post.category,
      orElse: () => Category(post.category, post.category, ''),
    );

    return post.title.toLowerCase().contains(q) ||
        post.body.toLowerCase().contains(q) ||
        post.authorName.toLowerCase().contains(q) ||
        post.category.toLowerCase().contains(q) ||
        category.name.toLowerCase().contains(q);
  }).toList();
}
