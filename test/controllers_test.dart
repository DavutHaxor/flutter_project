// Unit tests for the focused controllers that AppState composes.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthResponse, User;

import 'package:techblog/core/theme/theme_controller.dart';
import 'package:techblog/features/auth/data/auth_repository.dart';

import 'package:techblog/features/follows/data/follow_repository.dart';
import 'package:techblog/features/follows/state/follows_controller.dart';
import 'package:techblog/features/posts/data/bookmark_repository.dart';
import 'package:techblog/features/posts/models/favorite_author.dart';
import 'package:techblog/features/posts/data/post_repository.dart';
import 'package:techblog/features/posts/data/vote_repository.dart';
import 'package:techblog/features/posts/models/post.dart';
import 'package:techblog/features/posts/state/bookmarks_controller.dart';
import 'package:techblog/features/posts/state/posts_controller.dart';
import 'package:techblog/features/posts/state/votes_controller.dart';
import 'package:techblog/state/app_state.dart';

class _FakeFollowRepository implements FollowRepository {
  final rows = <String, List<FavoriteAuthor>>{};
  bool fail = false;

  @override
  Future<List<FavoriteAuthor>> fetchFollowing(String userId) async =>
      List.of(rows[userId] ?? const []);

  @override
  Future<void> follow(String userId, FavoriteAuthor author) async {
    if (fail) throw Exception('offline');
    final list = rows.putIfAbsent(userId, () => []);
    list.removeWhere((a) => a.id == author.id);
    list.insert(0, author);
  }

  @override
  Future<void> unfollow(String userId, String authorId) async {
    if (fail) throw Exception('offline');
    rows[userId]?.removeWhere((a) => a.id == authorId);
  }
}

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

  group('FollowsController', () {
    test('follows per user, newest first, and unfollows', () async {
      final repo = _FakeFollowRepository();
      final f = FollowsController(repository: repo);
      await f.setUser('u1');
      await f.toggle(authorId: 'a1', authorName: 'Ada');
      await f.toggle(authorId: 'a2', authorName: 'Linus');
      expect(f.following.map((a) => a.id), ['a2', 'a1']);

      await f.setUser('u2');
      expect(f.following, isEmpty);

      await f.setUser('u1');
      expect(f.followingIds, {'a1', 'a2'});
      await f.toggle(authorId: 'a1', authorName: 'Ada');
      expect(f.isFollowing('a1'), isFalse);
      expect(repo.rows['u1']!.map((a) => a.id), ['a2']);
    });

    test('cannot follow yourself; failures roll back', () async {
      final repo = _FakeFollowRepository();
      final f = FollowsController(repository: repo);
      await f.setUser('u1');
      await f.toggle(authorId: 'u1', authorName: 'Me');
      expect(f.following, isEmpty);

      repo.fail = true;
      await expectLater(
          f.toggle(authorId: 'a1', authorName: 'Ada'), throwsException);
      expect(f.isFollowing('a1'), isFalse);
    });

    test('uploads old local favourites once', () async {
      SharedPreferences.setMockInitialValues({
        'favorite_authors_u1': '[{"id":"a9","name":"Grace"}]',
      });
      final repo = _FakeFollowRepository();
      final f = FollowsController(repository: repo);
      await f.setUser('u1');
      expect(f.following.single.name, 'Grace');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('favorite_authors_u1'), isNull);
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

  group('AppState', () {
    test('signing in and out reloads votes, bookmarks, follows, role',
        () async {
      final votes = _FakeVoteRepository()..votes['u1'] = {'p1': 1};
      final bookmarks = _FakeBookmarkRepository()..saved['u1'] = ['p2'];
      final state = AppState(
        postRepository: _FakePostRepository(),
        authRepository: _FakeAuthRepository(),
        voteRepository: votes,
        bookmarkRepository: bookmarks,
        followRepository: _FakeFollowRepository()
          ..rows['u1'] = [const FavoriteAuthor(id: 'a1', name: 'Ada')],
      );

      state.auth.setUser(_user('u1'));
      await pumpEventQueue();
      expect(state.votes.myVoteOn('p1'), 1);
      expect(state.bookmarks.savedIds, ['p2']);
      expect(state.follows.isFollowing('a1'), isTrue);
      expect(state.auth.isWriter, isTrue);

      await state.auth.logout();
      await pumpEventQueue();
      expect(state.votes.myVotes, isEmpty);
      expect(state.bookmarks.savedIds, isEmpty);
      expect(state.follows.following, isEmpty);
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

  group('ThemeController', () {
    test('firstLaunch is true only once', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      final a = ThemeController();
      await a.init();
      expect(a.firstLaunch, isTrue);
      final b = ThemeController();
      await b.init();
      expect(b.firstLaunch, isFalse);
    });
  });
}
