// Unit tests for the focused controllers that AppState composes.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthResponse, User;

import 'package:techblog/features/auth/data/auth_repository.dart';

import 'package:techblog/features/categories/state/category_selection.dart';
import 'package:techblog/features/posts/data/post_repository.dart';
import 'package:techblog/features/posts/models/post.dart';
import 'package:techblog/features/posts/state/favorites_controller.dart';
import 'package:techblog/features/posts/state/likes_controller.dart';
import 'package:techblog/features/posts/state/posts_controller.dart';
import 'package:techblog/state/app_state.dart';

class _FakePostRepository implements PostRepository {
  final liked = <String, Set<String>>{};
  final likeCalls = <String>[];
  final deleted = <String>[];
  final pendingLikes = <String, Completer<Set<String>>>{};
  List<Post> posts = [];

  @override
  Future<List<Post>> fetchPosts() async => List.of(posts);

  @override
  Future<List<Post>> fetchPostsByAuthor(String authorId) async => [];

  @override
  Future<Set<String>> fetchLikedPostIds(String userId) {
    final pending = pendingLikes[userId];
    if (pending != null) return pending.future;
    return Future.value({...?liked[userId]});
  }

  @override
  Future<void> like(String userId, String postId) async =>
      likeCalls.add('like $userId $postId');

  @override
  Future<void> unlike(String userId, String postId) async =>
      likeCalls.add('unlike $userId $postId');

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
  Future<void> deletePost(String postId) async => deleted.add(postId);
}

class _FakeAuthRepository implements AuthRepository {
  @override
  User? get currentUser => null;

  @override
  Future<UserProfile?> fetchProfile(String userId) async =>
      const UserProfile(username: 'ada', role: 'writer');

  @override
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) =>
      throw UnimplementedError();

  @override
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String username,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> signOut() async {}

  @override
  Future<void> deleteAccount() async {}
}

User _user(String id) => User(
      id: id,
      appMetadata: const {},
      userMetadata: const {},
      aud: 'authenticated',
      createdAt: '2024-01-01T00:00:00Z',
    );

Post _post(String id) => Post(
      id: id,
      title: 'T$id',
      body: '',
      category: 'web',
      authorName: 'Ada',
      createdAt: DateTime(2024),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('LikesController', () {
    test('loads the user\'s likes and toggles them', () async {
      final repo = _FakePostRepository()..liked['u1'] = {'p1'};
      final likes = LikesController(repository: repo);

      await likes.setUser('u1');
      expect(likes.likedIds, {'p1'});

      await likes.toggle('p1');
      await likes.toggle('p2');
      expect(likes.likedIds, {'p2'});
      expect(repo.likeCalls, ['unlike u1 p1', 'like u1 p2']);
    });

    test('ignores toggles while signed out', () async {
      final repo = _FakePostRepository();
      final likes = LikesController(repository: repo);
      await likes.toggle('p1');
      expect(likes.likedIds, isEmpty);
      expect(repo.likeCalls, isEmpty);
    });

    test('drops a stale load when the user changes mid-flight', () async {
      final repo = _FakePostRepository();
      final slow = Completer<Set<String>>();
      repo.pendingLikes['old'] = slow;
      final likes = LikesController(repository: repo);

      final first = likes.setUser('old');
      await likes.setUser(null);
      slow.complete({'leaked'});
      await first;

      expect(likes.likedIds, isEmpty);
    });
  });

  group('FavoritesController', () {
    test('persists favorites per user', () async {
      final favs = FavoritesController();
      await favs.setUser('u1');
      await favs.toggle(authorId: 'a1', authorName: 'Ada');
      expect(favs.isFavorite('a1'), isTrue);

      await favs.setUser('u2');
      expect(favs.favoriteAuthors, isEmpty);

      await favs.setUser('u1');
      expect(favs.favoriteAuthors.single.name, 'Ada');
    });

    test('cannot favorite yourself', () async {
      final favs = FavoritesController();
      await favs.setUser('u1');
      await favs.toggle(authorId: 'u1', authorName: 'Me');
      expect(favs.favoriteAuthors, isEmpty);
    });
  });

  group('PostsController', () {
    test('delete removes the post locally', () async {
      final repo = _FakePostRepository()..posts = [_post('1'), _post('2')];
      final c = PostsController(repository: repo);
      await c.load();
      await c.delete('1');
      expect(c.posts.map((p) => p.id), ['2']);
      expect(repo.deleted, ['1']);
    });
  });

  group('CategorySelection', () {
    test('notifies only on change', () {
      final sel = CategorySelection();
      var calls = 0;
      sel.addListener(() => calls++);
      sel.select('web');
      sel.select('web');
      sel.select(null);
      expect(calls, 2);
      expect(sel.selected, isNull);
    });
  });

  group('AppState', () {
    test('signing in and out reloads likes, favorites and role', () async {
      final repo = _FakePostRepository()..liked['u1'] = {'p1'};
      final state = AppState(
        postRepository: repo,
        authRepository: _FakeAuthRepository(),
      );
      await state.favorites.setUser('u1');
      await state.favorites.toggle(authorId: 'a1', authorName: 'Ada');
      await state.favorites.setUser(null);

      state.auth.setUser(_user('u1'));
      await pumpEventQueue();
      expect(state.likes.likedIds, {'p1'});
      expect(state.favorites.isFavorite('a1'), isTrue);
      expect(state.auth.isWriter, isTrue);

      await state.auth.logout();
      await pumpEventQueue();
      expect(state.likes.likedIds, isEmpty);
      expect(state.favorites.favoriteAuthors, isEmpty);
      expect(state.auth.role, isNull);
    });

    test('deleting a post also forgets its like', () async {
      final repo = _FakePostRepository()
        ..posts = [_post('1')]
        ..liked['u1'] = {'1'};
      final state = AppState(postRepository: repo);
      await state.likes.setUser('u1');
      await state.postsController.load();

      await state.deletePost('1');
      expect(state.postsController.posts, isEmpty);
      expect(state.likes.likedIds, isEmpty);
    });

    test('createPost requires a signed-in user', () {
      final state = AppState(postRepository: _FakePostRepository());
      expect(
        () => state.createPost(title: 't', body: 'b', category: 'web'),
        throwsStateError,
      );
    });
  });
}
