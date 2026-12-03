// Verifies that AppState depends on repositories (not Supabase directly),
// so it can be exercised in isolation with a fake.
import 'package:flutter_test/flutter_test.dart';

import 'package:techblog/features/posts/data/post_repository.dart';
import 'package:techblog/features/posts/models/post.dart';
import 'package:techblog/state/app_state.dart';

class _FakePostRepository implements PostRepository {
  @override
  Future<List<Post>> fetchPosts() async => [
        Post(
          id: '1',
          title: 'Hello world',
          body: 'Body',
          category: 'web',
          authorName: 'Ada',
          createdAt: DateTime(2024, 1, 1),
        ),
      ];

  @override
  Future<List<Post>> fetchPostsByAuthor(String authorId) async => [];

  @override
  Future<Set<String>> fetchLikedPostIds(String userId) async => {};

  @override
  Future<void> like(String userId, String postId) async {}

  @override
  Future<void> unlike(String userId, String postId) async {}

  @override
  Future<void> createPost({
    required String title,
    required String body,
    required String category,
    required String authorId,
    required String authorName,
    String? imageUrl,
  }) async {}

  @override
  Future<void> updatePost(
    String postId, {
    required String title,
    required String body,
    required String category,
    String? imageUrl,
  }) async {}

  @override
  Future<void> deletePost(String postId) async {}
}

void main() {
  test('AppState wires the injected repository into its controllers', () async {
    final state = AppState(postRepository: _FakePostRepository());

    await state.postsController.load();

    expect(state.postsController.loading, isFalse);
    expect(state.postsController.posts.single.title, 'Hello world');
  });
}
