import '../core/theme/theme_controller.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/state/auth_controller.dart';
import '../features/categories/state/category_selection.dart';
import '../features/posts/data/post_repository.dart';
import '../features/posts/state/favorites_controller.dart';
import '../features/posts/state/likes_controller.dart';
import '../features/posts/state/posts_controller.dart';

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
  })  : auth = AuthController(repository: authRepository),
        postsController = PostsController(repository: postRepository),
        likes = LikesController(repository: postRepository),
        favorites = FavoritesController(),
        theme = ThemeController(),
        categorySelection = CategorySelection() {
    auth.addListener(_onAuthChanged);
  }

  final AuthController auth;
  final PostsController postsController;
  final LikesController likes;
  final FavoritesController favorites;
  final ThemeController theme;
  final CategorySelection categorySelection;

  String? _lastUserId;

  /// Reloads per-user data when the signed-in user changes.
  void _onAuthChanged() {
    final id = auth.user?.id;
    if (id == _lastUserId) return;
    _lastUserId = id;
    likes.setUser(id);
    favorites.setUser(id);
  }

  void dispose() {
    auth.removeListener(_onAuthChanged);
    for (final c in [
      auth,
      postsController,
      likes,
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

  /// Deletes a post and forgets the user's like on it.
  Future<void> deletePost(String postId) async {
    await postsController.delete(postId);
    likes.forget(postId);
  }
}

/// Global app state instance.
final appState = AppState();
