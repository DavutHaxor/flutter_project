import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show User;

import '../core/theme/theme_controller.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/state/auth_controller.dart';
import '../features/categories/state/category_selection.dart';
import '../features/posts/data/post_repository.dart';
import '../features/posts/models/favorite_author.dart';
import '../features/posts/models/post.dart';
import '../features/posts/state/favorites_controller.dart';
import '../features/posts/state/likes_controller.dart';
import '../features/posts/state/posts_controller.dart';

// ============================================================
// 🧠 APP STATE — composition root over focused controllers
// ============================================================
/// Owns one controller per concern and wires them together (e.g. a user
/// change reloads likes and favorites). It re-notifies whenever any
/// controller changes, so existing `appState.addListener` widgets keep
/// working. New code should prefer the controllers directly
/// (`appState.auth`, `appState.postsController`, ...).
class AppState extends ChangeNotifier {
  AppState({
    PostRepository? postRepository,
    AuthRepository? authRepository,
  })  : auth = AuthController(repository: authRepository),
        postsController = PostsController(repository: postRepository),
        likes = LikesController(repository: postRepository),
        favorites = FavoritesController(),
        theme = ThemeController(),
        categorySelection = CategorySelection() {
    for (final c in _controllers) {
      c.addListener(notifyListeners);
    }
    auth.addListener(_onAuthChanged);
  }

  final AuthController auth;
  final PostsController postsController;
  final LikesController likes;
  final FavoritesController favorites;
  final ThemeController theme;
  final CategorySelection categorySelection;

  List<ChangeNotifier> get _controllers =>
      [auth, postsController, likes, favorites, theme, categorySelection];

  String? _lastUserId;

  /// Reloads per-user data when the signed-in user changes.
  void _onAuthChanged() {
    final id = auth.user?.id;
    if (id == _lastUserId) return;
    _lastUserId = id;
    likes.setUser(id);
    favorites.setUser(id);
  }

  @override
  void dispose() {
    auth.removeListener(_onAuthChanged);
    for (final c in _controllers) {
      c
        ..removeListener(notifyListeners)
        ..dispose();
    }
    super.dispose();
  }

  // ---- Auth ------------------------------------------------
  User? get user => auth.user;
  String? get username => auth.username;
  String? get role => auth.role;
  bool get isLoggedIn => auth.isLoggedIn;
  bool get isWriter => auth.isWriter;
  bool get isAdmin => auth.isAdmin;

  void syncCurrentUser() => auth.syncCurrentUser();
  void setUser(User? u) => auth.setUser(u);
  Future<void> loadProfile() => auth.loadProfile();
  Future<void> signIn({required String email, required String password}) =>
      auth.signIn(email: email, password: password);
  Future<void> signUp({
    required String email,
    required String password,
    required String username,
  }) =>
      auth.signUp(email: email, password: password, username: username);
  Future<void> logout() => auth.logout();
  Future<void> deleteAccount() => auth.deleteAccount();

  // ---- Posts -----------------------------------------------
  List<Post> get posts => postsController.posts;
  bool get loading => postsController.loading;

  Future<void> loadPosts() => postsController.load();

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

  Future<void> deletePost(String postId) async {
    await postsController.delete(postId);
    likes.forget(postId);
  }

  // ---- Likes -----------------------------------------------
  Set<String> get likedIds => likes.likedIds;
  Future<void> loadLikes() => likes.reload();
  Future<void> toggleLike(String postId) => likes.toggle(postId);

  // ---- Favorite authors -----------------------------------
  List<FavoriteAuthor> get favoriteAuthors => favorites.favoriteAuthors;
  bool isFavoriteAuthor(String authorId) => favorites.isFavorite(authorId);
  Future<void> loadFavoriteAuthors() => favorites.setUser(auth.user?.id);
  Future<void> toggleFavoriteAuthor({
    required String authorId,
    required String authorName,
  }) =>
      favorites.toggle(authorId: authorId, authorName: authorName);

  // ---- Theme -----------------------------------------------
  ThemeMode get themeMode => theme.themeMode;
  bool get isDark => theme.isDark;
  Future<void> initTheme() => theme.init();
  Future<void> setThemeMode(ThemeMode mode) => theme.setThemeMode(mode);
  void setPlatformBrightness(Brightness b) => theme.setPlatformBrightness(b);

  // ---- Navigation ------------------------------------------
  String? get selectedCategory => categorySelection.selected;
  void selectCategory(String? id) => categorySelection.select(id);
}

/// Global app state instance.
final appState = AppState();
