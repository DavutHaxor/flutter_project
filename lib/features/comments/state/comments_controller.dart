import 'package:flutter/foundation.dart';

import '../data/comment_repository.dart';
import '../models/comment.dart';

// ============================================================
// 💬 COMMENTS CONTROLLER
// ============================================================
/// Holds the comments for one post. Kept feature-local instead of growing
/// the global AppState.
class CommentsController extends ChangeNotifier {
  CommentsController({required this.postId, CommentRepository? repository})
    : _repository = repository ?? const CommentRepository();

  final String postId;
  final CommentRepository _repository;

  List<Comment> comments = [];
  bool loading = true;
  bool sending = false;
  String? loadError;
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

  Future<void> load() async {
    loading = true;
    loadError = null;
    notifyListeners();

    try {
      comments = await _repository.fetchComments(postId);
    } catch (_) {
      loadError = 'Could not load comments.';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Creates a comment and appends it to the list. Throws on failure so the
  /// composer can show an error message.
  Future<void> add({
    required String body,
    required String authorId,
    required String authorName,
  }) async {
    sending = true;
    notifyListeners();

    try {
      final comment = await _repository.createComment(
        postId: postId,
        authorId: authorId,
        authorName: authorName,
        body: body,
      );
      comments = [...comments, comment];
    } finally {
      sending = false;
      notifyListeners();
    }
  }

  /// Deletes a comment. Throws on failure so the UI can report it.
  Future<void> delete(String commentId) async {
    await _repository.deleteComment(commentId);
    comments = comments.where((c) => c.id != commentId).toList();
    notifyListeners();
  }
}
