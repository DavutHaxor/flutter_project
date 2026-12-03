import '../../../core/config/supabase_config.dart';

// ============================================================
// 🔼 VOTE REPOSITORY — Reddit-style up/down votes on posts
// ============================================================
/// Reads/writes `post_votes` and the `post_scores` view.
class VoteRepository {
  const VoteRepository();

  /// Score (upvotes - downvotes) for every post that has votes.
  Future<Map<String, int>> fetchScores() async {
    final data = await supabase.from('post_scores').select('post_id, score');
    return {
      for (final row in data as List)
        row['post_id'] as String: (row['score'] as num).toInt(),
    };
  }

  /// The user's own votes: postId -> +1 / -1.
  Future<Map<String, int>> fetchMyVotes(String userId) async {
    final data = await supabase
        .from('post_votes')
        .select('post_id, value')
        .eq('user_id', userId);
    return {
      for (final row in data as List)
        row['post_id'] as String: (row['value'] as num).toInt(),
    };
  }

  /// Sets the vote to +1 / -1, or removes it when [value] is 0.
  Future<void> setVote(String userId, String postId, int value) async {
    if (value == 0) {
      await supabase
          .from('post_votes')
          .delete()
          .eq('user_id', userId)
          .eq('post_id', postId);
    } else {
      await supabase.from('post_votes').upsert({
        'user_id': userId,
        'post_id': postId,
        'value': value,
      });
    }
  }
}
