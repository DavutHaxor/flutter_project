import '../../../core/config/supabase_config.dart';

// ============================================================
// 😀 REACTION REPOSITORY — emoji reactions on comments
// ============================================================
/// One reaction row as stored in `comment_reactions`.
class ReactionRow {
  final String userId;
  final String commentId;
  final String emoji;
  const ReactionRow(this.userId, this.commentId, this.emoji);
}

class ReactionRepository {
  const ReactionRepository();

  /// Every reaction on every comment of [postId].
  Future<List<ReactionRow>> fetchForPost(String postId) async {
    final data = await supabase
        .from('comment_reactions')
        .select('user_id, comment_id, emoji')
        .eq('post_id', postId);
    return [
      for (final r in data as List)
        ReactionRow(
          r['user_id'] as String,
          r['comment_id'] as String,
          r['emoji'] as String,
        ),
    ];
  }

  Future<void> add({
    required String userId,
    required String postId,
    required String commentId,
    required String emoji,
  }) async {
    await supabase.from('comment_reactions').upsert({
      'user_id': userId,
      'post_id': postId,
      'comment_id': commentId,
      'emoji': emoji,
    });
  }

  Future<void> remove({
    required String userId,
    required String commentId,
    required String emoji,
  }) async {
    await supabase
        .from('comment_reactions')
        .delete()
        .eq('user_id', userId)
        .eq('comment_id', commentId)
        .eq('emoji', emoji);
  }
}
