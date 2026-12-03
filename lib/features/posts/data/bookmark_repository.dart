import '../../../core/config/supabase_config.dart';

// ============================================================
// 🔖 BOOKMARK REPOSITORY — X-style "save" for posts
// ============================================================
class BookmarkRepository {
  const BookmarkRepository();

  /// Saved post ids, newest first.
  Future<List<String>> fetchSavedPostIds(String userId) async {
    final data = await supabase
        .from('bookmarks')
        .select('post_id')
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return [for (final row in data as List) row['post_id'] as String];
  }

  Future<void> save(String userId, String postId) async {
    await supabase
        .from('bookmarks')
        .upsert({'user_id': userId, 'post_id': postId});
  }

  Future<void> unsave(String userId, String postId) async {
    await supabase
        .from('bookmarks')
        .delete()
        .eq('user_id', userId)
        .eq('post_id', postId);
  }
}
