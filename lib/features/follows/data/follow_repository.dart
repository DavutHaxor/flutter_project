import '../../../core/config/supabase_config.dart';
import '../../posts/models/favorite_author.dart';

// ============================================================
// 🔔 FOLLOW REPOSITORY — authors the user follows
// ============================================================
class FollowRepository {
  const FollowRepository();

  /// Followed authors, newest follow first.
  Future<List<FavoriteAuthor>> fetchFollowing(String userId) async {
    final data = await supabase
        .from('follows')
        .select('author_id, author_name')
        .eq('follower_id', userId)
        .order('created_at', ascending: false);
    return [
      for (final row in data as List)
        FavoriteAuthor(
          id: row['author_id'] as String,
          name: (row['author_name'] as String?) ?? 'Anonymous',
        ),
    ];
  }

  Future<void> follow(String userId, FavoriteAuthor author) async {
    await supabase.from('follows').upsert({
      'follower_id': userId,
      'author_id': author.id,
      'author_name': author.name,
    });
  }

  Future<void> unfollow(String userId, String authorId) async {
    await supabase
        .from('follows')
        .delete()
        .eq('follower_id', userId)
        .eq('author_id', authorId);
  }
}
