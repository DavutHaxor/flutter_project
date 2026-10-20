import 'package:flutter_test/flutter_test.dart';

import 'package:TechBlog/features/comments/data/comment_repository.dart';
import 'package:TechBlog/features/comments/models/comment.dart';
import 'package:TechBlog/features/comments/state/comments_controller.dart';

class _FakeCommentRepository implements CommentRepository {
  _FakeCommentRepository([List<Comment>? initial]) : comments = [...?initial];

  final List<Comment> comments;
  bool failFetch = false;
  bool failCreate = false;
  bool failDelete = false;
  int _nextId = 1;

  @override
  Future<List<Comment>> fetchComments(String postId) async {
    if (failFetch) throw Exception('fetch failed');
    return comments.where((c) => c.postId == postId).toList();
  }

  @override
  Future<Comment> createComment({
    required String postId,
    required String authorId,
    required String authorName,
    required String body,
  }) async {
    if (failCreate) throw Exception('create failed');
    final comment = Comment(
      id: 'new-${_nextId++}',
      postId: postId,
      authorId: authorId,
      authorName: authorName,
      body: body,
      createdAt: DateTime(2026, 1, 1),
    );
    comments.add(comment);
    return comment;
  }

  @override
  Future<void> deleteComment(String commentId) async {
    if (failDelete) throw Exception('delete failed');
    comments.removeWhere((c) => c.id == commentId);
  }
}

Comment _comment({
  String id = 'c1',
  String postId = 'p1',
  String authorId = 'u1',
  String authorName = 'Ada',
  String body = 'Hello',
}) => Comment(
  id: id,
  postId: postId,
  authorId: authorId,
  authorName: authorName,
  body: body,
  createdAt: DateTime(2026, 1, 1),
);

void main() {
  group('CommentsController', () {
    test('load populates comments for the post', () async {
      final repository = _FakeCommentRepository([
        _comment(id: 'c1'),
        _comment(id: 'c2', postId: 'other'),
      ]);
      final controller = CommentsController(
        postId: 'p1',
        repository: repository,
      );

      await controller.load();

      expect(controller.loading, isFalse);
      expect(controller.loadError, isNull);
      expect(controller.comments.map((c) => c.id), ['c1']);
    });

    test('load failure exposes a retryable error', () async {
      final repository = _FakeCommentRepository()..failFetch = true;
      final controller = CommentsController(
        postId: 'p1',
        repository: repository,
      );

      await controller.load();

      expect(controller.loading, isFalse);
      expect(controller.comments, isEmpty);
      expect(controller.loadError, isNotNull);
    });

    test('add appends the created comment', () async {
      final repository = _FakeCommentRepository();
      final controller = CommentsController(
        postId: 'p1',
        repository: repository,
      );

      await controller.add(
        body: 'Nice post',
        authorId: 'u2',
        authorName: 'Grace',
      );

      expect(controller.sending, isFalse);
      expect(controller.comments.single.body, 'Nice post');
      expect(controller.comments.single.authorName, 'Grace');
    });

    test('add failure clears the sending flag and rethrows', () async {
      final repository = _FakeCommentRepository()..failCreate = true;
      final controller = CommentsController(
        postId: 'p1',
        repository: repository,
      );

      await expectLater(
        controller.add(body: 'Hi', authorId: 'u2', authorName: 'Grace'),
        throwsException,
      );
      expect(controller.sending, isFalse);
      expect(controller.comments, isEmpty);
    });

    test('delete removes the comment', () async {
      final repository = _FakeCommentRepository([_comment()]);
      final controller = CommentsController(
        postId: 'p1',
        repository: repository,
      );
      await controller.load();

      await controller.delete('c1');

      expect(controller.comments, isEmpty);
      expect(repository.comments, isEmpty);
    });
  });

  test('Comment.fromMap parses a Supabase row', () {
    final comment = Comment.fromMap({
      'id': 'c1',
      'post_id': 'p1',
      'author_id': 'u1',
      'author_name': 'Ada',
      'body': 'Hello',
      'created_at': '2026-01-01T10:30:00Z',
    });

    expect(comment.id, 'c1');
    expect(comment.postId, 'p1');
    expect(comment.authorId, 'u1');
    expect(comment.authorName, 'Ada');
    expect(comment.body, 'Hello');
    expect(comment.createdAt, DateTime.utc(2026, 1, 1, 10, 30));
  });
}
