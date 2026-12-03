import 'package:flutter/foundation.dart';

import '../data/post_repository.dart';
import '../models/post.dart';

// ============================================================
// 📰 POSTS CONTROLLER — the feed and post CRUD
// ============================================================
class PostsController extends ChangeNotifier {
  PostsController({PostRepository? repository})
      : _repo = repository ?? const PostRepository();

  final PostRepository _repo;

  List<Post> posts = [];
  bool loading = true;

  Future<void> load() async {
    loading = true;
    notifyListeners();
    try {
      posts = await _repo.fetchPosts();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> create({
    required String title,
    required String body,
    required String category,
    required String authorId,
    required String authorName,
    String? imageUrl,
  }) async {
    await _repo.createPost(
      title: title,
      body: body,
      category: category,
      imageUrl: imageUrl,
      authorId: authorId,
      authorName: authorName,
    );
    await load();
  }

  Future<void> update(
    String postId, {
    required String title,
    required String body,
    required String category,
    String? imageUrl,
  }) async {
    await _repo.updatePost(
      postId,
      title: title,
      body: body,
      category: category,
      imageUrl: imageUrl,
    );
    await load();
  }

  Future<void> delete(String postId) async {
    await _repo.deletePost(postId);
    posts.removeWhere((p) => p.id == postId);
    notifyListeners();
  }
}
