import 'package:flutter/foundation.dart';

import '../data/reaction_repository.dart';

// ============================================================
// 😀 REACTIONS CONTROLLER — emoji reactions on one post's comments
// ============================================================
class ReactionsController extends ChangeNotifier {
  ReactionsController({required this.postId, ReactionRepository? repository})
      : _repo = repository ?? const ReactionRepository();

  /// Must match the CHECK constraint in the SQL migration.
  static const emojis = ['👍', '❤️', '😂', '😮', '😢', '🔥'];

  final String postId;
  final ReactionRepository _repo;

  /// commentId -> emoji -> count.
  final Map<String, Map<String, int>> _counts = {};

  /// "commentId|emoji" keys the current user has reacted with.
  final Set<String> _mine = {};
  String? _userId;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  static String _key(String commentId, String emoji) => '$commentId|$emoji';

  /// Emoji -> count for a comment, in [emojis] order, zero counts omitted.
  Map<String, int> countsFor(String commentId) {
    final c = _counts[commentId] ?? const {};
    return {
      for (final e in emojis)
        if ((c[e] ?? 0) > 0) e: c[e]!,
    };
  }

  bool reacted(String commentId, String emoji) =>
      _mine.contains(_key(commentId, emoji));

  /// Loads all reactions for the post; [userId] marks which are "mine".
  Future<void> load(String? userId) async {
    _userId = userId;
    try {
      final rows = await _repo.fetchForPost(postId);
      if (_userId != userId) return;
      _counts.clear();
      _mine.clear();
      for (final r in rows) {
        final m = _counts.putIfAbsent(r.commentId, () => {});
        m[r.emoji] = (m[r.emoji] ?? 0) + 1;
        if (r.userId == userId) _mine.add(_key(r.commentId, r.emoji));
      }
      notifyListeners();
    } catch (_) {
      // Reactions are optional decoration; comments still work without them.
    }
  }

  /// Adds or removes the user's [emoji] on a comment. Rolls back on failure.
  Future<void> toggle(String commentId, String emoji) async {
    final userId = _userId;
    if (userId == null) return;

    final had = reacted(commentId, emoji);
    _set(commentId, emoji, !had);
    try {
      if (had) {
        await _repo.remove(userId: userId, commentId: commentId, emoji: emoji);
      } else {
        await _repo.add(
          userId: userId,
          postId: postId,
          commentId: commentId,
          emoji: emoji,
        );
      }
    } catch (_) {
      if (_userId == userId) _set(commentId, emoji, had);
      rethrow;
    }
  }

  void _set(String commentId, String emoji, bool on) {
    final m = _counts.putIfAbsent(commentId, () => {});
    final k = _key(commentId, emoji);
    if (on && _mine.add(k)) {
      m[emoji] = (m[emoji] ?? 0) + 1;
    } else if (!on && _mine.remove(k)) {
      m[emoji] = ((m[emoji] ?? 1) - 1).clamp(0, 1 << 30);
    }
    notifyListeners();
  }
}
