import '../../../core/config/supabase_config.dart';
import '../models/comment.dart';

// ============================================================
// 💬 COMMENT REPOSITORY — Supabase access for comments
// ============================================================
/// All reads/writes against the `comments` table live here.
class CommentRepository {
  const CommentRepository();

  Future<List<Comment>> fetchComments(String postId) async {
    final data = await supabase
        .from('comments')
        .select()
        .eq('post_id', postId)
        .order('created_at', ascending: true);
    return (data as List)
        .map((e) => Comment.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<Comment> createComment({
    required String postId,
    required String authorId,
    required String authorName,
    required String body,
    String? parentId,
  }) async {
    final data = await supabase
        .from('comments')
        .insert({
          'post_id': postId,
          'author_id': authorId,
          'author_name': authorName,
          'body': body,
          'parent_id': ?parentId,
        })
        .select()
        .single();
    return Comment.fromMap(data);
  }

  Future<void> deleteComment(String commentId) async {
    await supabase.from('comments').delete().eq('id', commentId);
  }
}
