import '../../../core/config/supabase_config.dart';
import '../models/post.dart';

// ============================================================
// 📚 POST REPOSITORY — Supabase access for posts & likes
// ============================================================
/// All reads/writes against the `posts` and `likes` tables live here so the
/// rest of the app never talks to Supabase directly.
class PostRepository {
  const PostRepository();

  Future<List<Post>> fetchPosts() async {
    final data = await supabase
        .from('posts')
        .select()
        .order('created_at', ascending: false);
    return (data as List).map((e) => Post.fromMap(e)).toList();
  }

  Future<List<Post>> fetchPostsByAuthor(String authorId) async {
    final data = await supabase
        .from('posts')
        .select()
        .eq('author_id', authorId)
        .order('created_at', ascending: false);
    return (data as List).map((e) => Post.fromMap(e)).toList();
  }

  Future<Set<String>> fetchLikedPostIds(String userId) async {
    final data =
        await supabase.from('likes').select('post_id').eq('user_id', userId);
    return (data as List).map((e) => e['post_id'] as String).toSet();
  }

  Future<void> like(String userId, String postId) async {
    await supabase
        .from('likes')
        .insert({'user_id': userId, 'post_id': postId});
  }

  Future<void> unlike(String userId, String postId) async {
    await supabase
        .from('likes')
        .delete()
        .eq('user_id', userId)
        .eq('post_id', postId);
  }

  Future<void> createPost({
    required String title,
    required String body,
    required String category,
    required String authorId,
    required String authorName,
    String? imageUrl,
  }) async {
    await supabase.from('posts').insert({
      'title': title,
      'body': body,
      'category': category,
      'image_url': imageUrl,
      'author_id': authorId,
      'author_name': authorName,
    });
  }

  Future<void> updatePost(
    String postId, {
    required String title,
    required String body,
    required String category,
    String? imageUrl,
  }) async {
    await supabase.from('posts').update({
      'title': title,
      'body': body,
      'category': category,
      'image_url': imageUrl,
    }).eq('id', postId);
  }

  Future<void> deletePost(String postId) async {
    await supabase.from('posts').delete().eq('id', postId);
  }
}
