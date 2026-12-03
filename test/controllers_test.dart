// Unit tests for the focused controllers that AppState composes.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthResponse, User;

import 'package:techblog/features/auth/data/auth_repository.dart';

import 'package:techblog/features/categories/state/category_selection.dart';
import 'package:techblog/features/posts/data/bookmark_repository.dart';
import 'package:techblog/features/posts/data/post_repository.dart';
import 'package:techblog/features/posts/data/vote_repository.dart';
import 'package:techblog/features/posts/models/post.dart';
import 'package:techblog/features/posts/state/bookmarks_controller.dart';
import 'package:techblog/features/posts/state/favorites_controller.dart';
import 'package:techblog/features/posts/state/posts_controller.dart';
import 'package:techblog/features/posts/state/votes_controller.dart';
import 'package:techblog/state/app_state.dart';

class _FakePostRepository implements PostRepository {
  final deleted = <String>[];
  List<Post> posts = [];

  @override
  Future<List<Post>> fetchPosts() async => List.of(posts);

  @override
  Future<List<Post>> fetchPostsByAuthor(String authorId) async => [];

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

class _FakeVoteRepository implements VoteRepository {
  Map<String, int> scores = {};
  final votes = <String, Map<String, int>>{};
  final calls = <String>[];
  final pending = <String, Completer<Map<String, int>>>{};
  bool fail = false;

  @override
  Future<Map<String, int>> fetchScores() async => Map.of(scores);

  @override
  Future<Map<String, int>> fetchMyVotes(String userId) =>
      pending[userId]?.future ?? Future.value(Map.of(votes[userId] ?? {}));

  @override
  Future<void> setVote(String userId, String postId, int value) async {
    if (fail) throw Exception('offline');
    calls.add('$postId=$value');
  }
}

class _FakeBookmarkRepository implements BookmarkRepository {
  final saved = <String, List<String>>{};
  bool fail = false;

  @override
  Future<List<String>> fetchSavedPostIds(String userId) async =>
      List.of(saved[userId] ?? const []);

  @override
  Future<void> save(String userId, String postId) async {
    if (fail) throw Exception('offline');
  }

  @override
  Future<void> unsave(String userId, String postId) async {
    if (fail) throw Exception('offline');
  }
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

  group('VotesController', () {
    test('up, switch to down, press again to clear (Reddit rules)', () async {
      final repo = _FakeVoteRepository()..scores = {'p1': 10};
      final v = VotesController(repository: repo);
      await v.loadScores();
      await v.setUser('u1');

      await v.upvote('p1');
      expect((v.myVoteOn('p1'), v.scoreOf('p1')), (1, 11));

      await v.downvote('p1');
      expect((v.myVoteOn('p1'), v.scoreOf('p1')), (-1, 9));

      await v.downvote('p1');
      expect((v.myVoteOn('p1'), v.scoreOf('p1')), (0, 10));
      expect(repo.calls, ['p1=1', 'p1=-1', 'p1=0']);
    });

    test('rolls back the optimistic vote when saving fails', () async {
      final repo = _FakeVoteRepository()..fail = true;
      final v = VotesController(repository: repo);
      await v.setUser('u1');

      await expectLater(v.upvote('p1'), throwsException);
      expect(v.myVoteOn('p1'), 0);
      expect(v.scoreOf('p1'), 0);
    });

    test('ignores votes while signed out', () async {
      final repo = _FakeVoteRepository();
      final v = VotesController(repository: repo);
      await v.upvote('p1');
      expect(v.scoreOf('p1'), 0);
      expect(repo.calls, isEmpty);
    });

    test('drops a stale load when the user changes mid-flight', () async {
      final repo = _FakeVoteRepository();
      final slow = Completer<Map<String, int>>();
      repo.pending['old'] = slow;
      final v = VotesController(repository: repo);

      final first = v.setUser('old');
      await v.setUser(null);
      slow.complete({'leaked': 1});
      await first;

      expect(v.myVotes, isEmpty);
    });

    test('upvotedIds lists only positive votes', () async {
      final repo = _FakeVoteRepository()
        ..votes['u1'] = {'a': 1, 'b': -1, 'c': 1};
      final v = VotesController(repository: repo);
      await v.setUser('u1');
      expect(v.upvotedIds.toSet(), {'a', 'c'});
    });
  });

  group('BookmarksController', () {
    test('newest save comes first; unsave removes it', () async {
      final repo = _FakeBookmarkRepository()..saved['u1'] = ['old'];
      final b = BookmarksController(repository: repo);
      await b.setUser('u1');

      await b.toggle('new');
      expect(b.savedIds, ['new', 'old']);

      await b.toggle('old');
      expect(b.savedIds, ['new']);
    });

    test('rolls back when saving fails', () async {
      final repo = _FakeBookmarkRepository()..fail = true;
      final b = BookmarksController(repository: repo);
      await b.setUser('u1');

      await expectLater(b.toggle('p1'), throwsException);
      expect(b.isSaved('p1'), isFalse);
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
    test('signing in and out reloads votes, bookmarks, favorites, role',
        () async {
      final votes = _FakeVoteRepository()..votes['u1'] = {'p1': 1};
      final bookmarks = _FakeBookmarkRepository()..saved['u1'] = ['p2'];
      final state = AppState(
        postRepository: _FakePostRepository(),
        authRepository: _FakeAuthRepository(),
        voteRepository: votes,
        bookmarkRepository: bookmarks,
      );
      await state.favorites.setUser('u1');
      await state.favorites.toggle(authorId: 'a1', authorName: 'Ada');
      await state.favorites.setUser(null);

      state.auth.setUser(_user('u1'));
      await pumpEventQueue();
      expect(state.votes.myVoteOn('p1'), 1);
      expect(state.bookmarks.savedIds, ['p2']);
      expect(state.favorites.isFavorite('a1'), isTrue);
      expect(state.auth.isWriter, isTrue);

      await state.auth.logout();
      await pumpEventQueue();
      expect(state.votes.myVotes, isEmpty);
      expect(state.bookmarks.savedIds, isEmpty);
      expect(state.favorites.favoriteAuthors, isEmpty);
      expect(state.auth.role, isNull);
    });

    test('loading posts refreshes scores', () async {
      final votes = _FakeVoteRepository()..scores = {'1': 42};
      final state = AppState(
        postRepository: _FakePostRepository()..posts = [_post('1')],
        voteRepository: votes,
      );
      await state.postsController.load();
      await pumpEventQueue();
      expect(state.votes.scoreOf('1'), 42);
    });

    test('deleting a post forgets its vote and bookmark', () async {
      final state = AppState(
        postRepository: _FakePostRepository()..posts = [_post('1')],
        voteRepository: _FakeVoteRepository()..votes['u1'] = {'1': 1},
        bookmarkRepository: _FakeBookmarkRepository()..saved['u1'] = ['1'],
      );
      await state.votes.setUser('u1');
      await state.bookmarks.setUser('u1');
      await state.postsController.load();

      await state.deletePost('1');
      expect(state.postsController.posts, isEmpty);
      expect(state.votes.myVotes, isEmpty);
      expect(state.bookmarks.savedIds, isEmpty);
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
