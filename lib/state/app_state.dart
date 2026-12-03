import '../core/theme/theme_controller.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/state/auth_controller.dart';
import '../features/categories/state/category_selection.dart';
import '../features/posts/data/bookmark_repository.dart';
import '../features/posts/data/post_repository.dart';
import '../features/posts/data/vote_repository.dart';
import '../features/posts/state/bookmarks_controller.dart';
import '../features/posts/state/favorites_controller.dart';
import '../features/posts/state/posts_controller.dart';
import '../features/posts/state/votes_controller.dart';

// ============================================================
// 🧠 APP STATE — composition root over focused controllers
// ============================================================
/// Owns one controller per concern and wires the cross-cutting reactions
/// between them. Widgets listen to the specific controllers they render
/// (e.g. `Listenable.merge([appState.auth, appState.theme])`), never to
/// this object as a whole.
class AppState {
  AppState({
    PostRepository? postRepository,
    AuthRepository? authRepository,
    VoteRepository? voteRepository,
    BookmarkRepository? bookmarkRepository,
  })  : auth = AuthController(repository: authRepository),
        postsController = PostsController(repository: postRepository),
        votes = VotesController(repository: voteRepository),
        bookmarks = BookmarksController(repository: bookmarkRepository),
        favorites = FavoritesController(),
        theme = ThemeController(),
        categorySelection = CategorySelection() {
    auth.addListener(_onAuthChanged);
    postsController.addListener(_onPostsChanged);
  }

  final AuthController auth;
  final PostsController postsController;
  final VotesController votes;
  final BookmarksController bookmarks;
  final FavoritesController favorites;
  final ThemeController theme;
  final CategorySelection categorySelection;

  String? _lastUserId;
  Object? _lastPosts;

  /// Reloads per-user data when the signed-in user changes.
  void _onAuthChanged() {
    final id = auth.user?.id;
    if (id == _lastUserId) return;
    _lastUserId = id;
    votes.setUser(id);
    bookmarks.setUser(id);
    favorites.setUser(id);
  }

  /// Refreshes scores whenever a fresh post list arrives.
  void _onPostsChanged() {
    final posts = postsController.posts;
    if (postsController.loading || identical(posts, _lastPosts)) return;
    _lastPosts = posts;
    votes.loadScores();
  }

  void dispose() {
    auth.removeListener(_onAuthChanged);
    postsController.removeListener(_onPostsChanged);
    for (final c in [
      auth,
      postsController,
      votes,
      bookmarks,
      favorites,
      theme,
      categorySelection,
    ]) {
      c.dispose();
    }
  }

  // ---- Actions that span several controllers ----------------

  /// Creates a post as the signed-in user.
  Future<void> createPost({
    required String title,
    required String body,
    required String category,
    String? imageUrl,
  }) {
    final u = auth.user;
    if (u == null) throw StateError('Must be signed in to create a post.');
    return postsController.create(
      title: title,
      body: body,
      category: category,
      imageUrl: imageUrl,
      authorId: u.id,
      authorName: auth.username ?? 'Anonymous',
    );
  }

  Future<void> updatePost(
    String postId, {
    required String title,
    required String body,
    required String category,
    String? imageUrl,
  }) =>
      postsController.update(
        postId,
        title: title,
        body: body,
        category: category,
        imageUrl: imageUrl,
      );

  /// Deletes a post and forgets its votes and bookmark.
  Future<void> deletePost(String postId) async {
    await postsController.delete(postId);
    votes.forget(postId);
    bookmarks.forget(postId);
  }
}

/// Global app state instance.
final appState = AppState();
