// ============================================================
// 💬 COMMENT MODEL
// ============================================================
class Comment {
  final String id;
  final String postId;
  final String authorId;
  final String authorName;
  final String body;
  final DateTime createdAt;

  const Comment({
    required this.id,
    required this.postId,
    required this.authorId,
    required this.authorName,
    required this.body,
    required this.createdAt,
  });

  factory Comment.fromMap(Map<String, dynamic> map) => Comment(
    id: map['id'] as String,
    postId: map['post_id'] as String,
    authorId: map['author_id'] as String,
    authorName: (map['author_name'] as String?) ?? 'Anonymous',
    body: (map['body'] as String?) ?? '',
    createdAt:
        DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
  );
}
