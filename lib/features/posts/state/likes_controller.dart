import 'package:flutter/foundation.dart';

import '../data/post_repository.dart';

// ============================================================
// ❤️ LIKES CONTROLLER — which posts the current user liked
// ============================================================
class LikesController extends ChangeNotifier {
  LikesController({PostRepository? repository})
      : _repo = repository ?? const PostRepository();

  final PostRepository _repo;

  Set<String> likedIds = {};
  String? _userId;

  /// Switches to [userId] (null = signed out) and reloads.
  Future<void> setUser(String? userId) async {
    _userId = userId;
    likedIds = {};
    notifyListeners();
    if (userId == null) return;
    final ids = await _repo.fetchLikedPostIds(userId);
    if (_userId != userId) return; // user changed while loading
    likedIds = ids;
    notifyListeners();
  }

  Future<void> reload() => setUser(_userId);

  Future<void> toggle(String postId) async {
    final userId = _userId;
    if (userId == null) return;
    if (likedIds.remove(postId)) {
      notifyListeners();
      await _repo.unlike(userId, postId);
    } else {
      likedIds.add(postId);
      notifyListeners();
      await _repo.like(userId, postId);
    }
  }

  /// Drops a post that no longer exists.
  void forget(String postId) {
    if (likedIds.remove(postId)) notifyListeners();
  }
}
