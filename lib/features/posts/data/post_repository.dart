import '../../../core/config/supabase_config.dart';
import '../models/post.dart';

// ============================================================
// 📚 POST REPOSITORY — Supabase access for posts
// ============================================================
/// All reads/writes against the `posts` table live here so the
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
