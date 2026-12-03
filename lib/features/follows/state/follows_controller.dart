import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../posts/models/favorite_author.dart';
import '../data/follow_repository.dart';

// ============================================================
// 🔔 FOLLOWS CONTROLLER — followed authors, stored on the server
// ============================================================
/// On first sign-in after the update, the old device-local
/// "favourite authors" are uploaded as follows, then the local copy is
/// removed.
class FollowsController extends ChangeNotifier {
  FollowsController({FollowRepository? repository})
      : _repo = repository ?? const FollowRepository();

  final FollowRepository _repo;
  static const _legacyPrefix = 'favorite_authors_';

  /// Followed authors, newest first.
  List<FavoriteAuthor> following = [];
  String? _userId;

  bool isFollowing(String? authorId) =>
      authorId != null && following.any((a) => a.id == authorId);

  Set<String> get followingIds => {for (final a in following) a.id};

  /// Switches to [userId] (null = signed out) and loads their follows.
  Future<void> setUser(String? userId) async {
    _userId = userId;
    following = [];
    notifyListeners();
    if (userId == null) return;

    await _migrateLegacy(userId);
    final loaded = await _repo.fetchFollowing(userId);
    if (_userId != userId) return; // user changed while loading
    following = loaded;
    notifyListeners();
  }

  /// Follows or unfollows. Rolls back and rethrows on failure.
  Future<void> toggle({
    required String authorId,
    required String authorName,
  }) async {
    final userId = _userId;
    if (userId == null || authorId == userId) return;

    final before = following;
    final wasFollowing = isFollowing(authorId);
    following = wasFollowing
        ? following.where((a) => a.id != authorId).toList()
        : [FavoriteAuthor(id: authorId, name: authorName), ...following];
    notifyListeners();
    try {
      if (wasFollowing) {
        await _repo.unfollow(userId, authorId);
      } else {
        await _repo.follow(
            userId, FavoriteAuthor(id: authorId, name: authorName));
      }
    } catch (_) {
      if (_userId == userId) {
        following = before;
        notifyListeners();
      }
      rethrow;
    }
  }

  Future<void> _migrateLegacy(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_legacyPrefix$userId';
      final raw = prefs.getString(key);
      if (raw == null) return;
      final authors = raw.isEmpty
          ? const <FavoriteAuthor>[]
          : (jsonDecode(raw) as List)
              .map((e) =>
                  FavoriteAuthor.fromJson(Map<String, dynamic>.from(e as Map)))
              .where((a) => a.id != userId);
      for (final a in authors) {
        await _repo.follow(userId, a);
      }
      await prefs.remove(key);
    } catch (_) {
      // Keep the local copy and retry on the next sign-in.
    }
  }
}
