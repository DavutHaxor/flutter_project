import 'package:flutter/foundation.dart';

import '../data/bookmark_repository.dart';

// ============================================================
// 🔖 BOOKMARKS CONTROLLER — the user's saved posts
// ============================================================
class BookmarksController extends ChangeNotifier {
  BookmarksController({BookmarkRepository? repository})
      : _repo = repository ?? const BookmarkRepository();

  final BookmarkRepository _repo;

  /// Saved post ids, newest first.
  List<String> savedIds = [];
  String? _userId;

  bool isSaved(String postId) => savedIds.contains(postId);

  /// Switches to [userId] (null = signed out) and loads their bookmarks.
  Future<void> setUser(String? userId) async {
    _userId = userId;
    savedIds = [];
    notifyListeners();
    if (userId == null) return;
    final ids = await _repo.fetchSavedPostIds(userId);
    if (_userId != userId) return; // user changed while loading
    savedIds = ids;
    notifyListeners();
  }

  /// Saves or unsaves a post. Rolls back and rethrows on failure.
  Future<void> toggle(String postId) async {
    final userId = _userId;
    if (userId == null) return;

    final wasSaved = isSaved(postId);
    _set(postId, !wasSaved);
    try {
      if (wasSaved) {
        await _repo.unsave(userId, postId);
      } else {
        await _repo.save(userId, postId);
      }
    } catch (_) {
      if (_userId == userId) _set(postId, wasSaved);
      rethrow;
    }
  }

  void _set(String postId, bool saved) {
    savedIds = saved
        ? [postId, ...savedIds.where((id) => id != postId)]
        : savedIds.where((id) => id != postId).toList();
    notifyListeners();
  }

  /// Drops a post that no longer exists.
  void forget(String postId) {
    if (!isSaved(postId)) return;
    savedIds = savedIds.where((id) => id != postId).toList();
    notifyListeners();
  }
}
