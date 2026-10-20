import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/theme/app_colors.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/posts/data/post_repository.dart';
import '../features/posts/models/favorite_author.dart';
import '../features/posts/models/post.dart';

// ============================================================
// 🧠 APP STATE
// ============================================================
/// Single source of truth for auth, posts, likes and theme. Data access is
/// delegated to the injected repositories so this class holds only state.
class AppState extends ChangeNotifier {
  AppState({
    PostRepository? postRepository,
    AuthRepository? authRepository,
  })  : _postRepo = postRepository ?? const PostRepository(),
        _authRepo = authRepository ?? const AuthRepository();

  final PostRepository _postRepo;
  final AuthRepository _authRepo;

  List<Post> posts = [];
  Set<String> likedIds = {};
  List<FavoriteAuthor> favoriteAuthors = [];
  User? user;
  String? username;
  String? role;
  bool loading = true;

  ThemeMode themeMode = ThemeMode.system;
  bool _platformDark = false;

  static const _themeKey = 'theme_mode';
  static const _favoritesPrefix = 'favorite_authors_';

  bool get isWriter => role == 'writer' || role == 'admin';
  bool get isAdmin => role == 'admin';
  bool get isLoggedIn => user != null;

  /// Effective dark state: an explicit Light/Dark choice wins, otherwise
  /// the current platform (system) brightness decides.
  bool get isDark =>
      themeMode == ThemeMode.dark ||
      (themeMode == ThemeMode.system && _platformDark);

  /// Loads the persisted theme choice. Called once during startup.
  Future<void> initTheme() async {
    _platformDark = WidgetsBinding
            .instance.platformDispatcher.platformBrightness ==
        Brightness.dark;
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_themeKey);
    if (saved != null) {
      themeMode = ThemeMode.values.firstWhere(
        (m) => m.name == saved,
        orElse: () => ThemeMode.system,
      );
    }
    AppColors.dark = isDark;
    notifyListeners();
  }

  /// Applies and persists a theme choice.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (themeMode == mode) return;
    themeMode = mode;
    AppColors.dark = isDark;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode.name);
  }

  /// Keeps the effective theme in sync with system brightness changes.
  void setPlatformBrightness(Brightness brightness) {
    final platformDark = brightness == Brightness.dark;
    if (_platformDark == platformDark) return;
    _platformDark = platformDark;
    AppColors.dark = isDark;
    notifyListeners();
  }

  /// Currently open category in the Categories tab (null = grid view).
  String? selectedCategory;

  void selectCategory(String? id) {
    selectedCategory = id;
    notifyListeners();
  }

  Future<void> loadPosts() async {
    loading = true;
    notifyListeners();
    posts = await _postRepo.fetchPosts();
    loading = false;
    notifyListeners();
  }

  Future<void> loadLikes() async {
    if (user == null) {
      likedIds = {};
      notifyListeners();
      return;
    }
    likedIds = await _postRepo.fetchLikedPostIds(user!.id);
    notifyListeners();
  }

  /// Key used to keep each account's favorite authors separate on the device.
  String _favoritesKey(String userId) => '$_favoritesPrefix$userId';

  bool isFavoriteAuthor(String authorId) =>
      favoriteAuthors.any((a) => a.id == authorId);

  /// Loads the current user's bookmarked authors from local storage.
  Future<void> loadFavoriteAuthors() async {
    final userId = user?.id;
    if (userId == null) {
      favoriteAuthors = [];
      notifyListeners();
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      // The user may have signed out while prefs were loading.
      if (user?.id != userId) return;

      final raw = prefs.getString(_favoritesKey(userId));
      if (raw == null || raw.isEmpty) {
        favoriteAuthors = [];
      } else {
        final decoded = jsonDecode(raw) as List<dynamic>;
        favoriteAuthors = decoded
            .map((e) => FavoriteAuthor.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ))
            .toList();
      }
    } catch (_) {
      favoriteAuthors = [];
    }
    notifyListeners();
  }

  /// Adds or removes an author from the current user's favorites.
  Future<void> toggleFavoriteAuthor({
    required String authorId,
    required String authorName,
  }) async {
    final userId = user?.id;
    if (userId == null || authorId == userId) return;

    if (isFavoriteAuthor(authorId)) {
      favoriteAuthors.removeWhere((a) => a.id == authorId);
    } else {
      favoriteAuthors.insert(
        0,
        FavoriteAuthor(id: authorId, name: authorName),
      );
    }
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _favoritesKey(userId),
      jsonEncode(favoriteAuthors.map((a) => a.toJson()).toList()),
    );
  }

  Future<void> loadProfile() async {
    if (user == null) {
      username = null;
      role = null;
      notifyListeners();
      return;
    }
    try {
      final profile = await _authRepo.fetchProfile(user!.id);
      username = profile?.username ?? user?.userMetadata?['username'] as String?;
      role = profile?.role ?? 'reader';
    } catch (e) {
      username = user?.userMetadata?['username'] as String?;
      role = 'reader';
    }
    notifyListeners();
  }

  Future<void> toggleLike(String postId) async {
    if (user == null) return;
    if (likedIds.contains(postId)) {
      likedIds.remove(postId);
      notifyListeners();
      await _postRepo.unlike(user!.id, postId);
    } else {
      likedIds.add(postId);
      notifyListeners();
      await _postRepo.like(user!.id, postId);
    }
  }

  Future<void> createPost({
    required String title,
    required String body,
    required String category,
    String? imageUrl,
  }) async {
    await _postRepo.createPost(
      title: title,
      body: body,
      category: category,
      imageUrl: imageUrl,
      authorId: user!.id,
      authorName: username ?? 'Anonymous',
    );
    await loadPosts();
  }

  Future<void> deletePost(String postId) async {
    await _postRepo.deletePost(postId);
    posts.removeWhere((p) => p.id == postId);
    likedIds.remove(postId);
    notifyListeners();
  }

  Future<void> updatePost(
    String postId, {
    required String title,
    required String body,
    required String category,
    String? imageUrl,
  }) async {
    await _postRepo.updatePost(
      postId,
      title: title,
      body: body,
      category: category,
      imageUrl: imageUrl,
    );
    await loadPosts();
  }

  /// Pulls the persisted session's user into state (called on startup).
  void syncCurrentUser() => setUser(_authRepo.currentUser);

  Future<void> signIn({required String email, required String password}) async {
    final res = await _authRepo.signIn(email: email, password: password);
    setUser(res.user);
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String username,
  }) async {
    final res = await _authRepo.signUp(
      email: email,
      password: password,
      username: username,
    );
    setUser(res.user);
  }

  Future<void> logout() async {
    await _authRepo.signOut();
    setUser(null);
  }

  Future<void> deleteAccount() async {
    await _authRepo.deleteAccount();
    await _authRepo.signOut();
    setUser(null);
  }

  void setUser(User? u) {
    user = u;
    username = u?.userMetadata?['username'] as String?;
    role = null;
    notifyListeners();
    if (u != null) {
      loadProfile();
      loadLikes();
      loadFavoriteAuthors();
    } else {
      likedIds = {};
      favoriteAuthors = [];
      notifyListeners();
    }
  }
}

/// Global app state instance.
final appState = AppState();
