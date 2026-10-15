// ============================================================
// 📦 POST MODEL
// ============================================================
class Post {
  final String id;
  final String title;
  final String body;
  final String? imageUrl;
  final String category;
  final String authorName;
  final String? authorId;
  final DateTime createdAt;

  Post({
    required this.id,
    required this.title,
    required this.body,
    this.imageUrl,
    required this.category,
    required this.authorName,
    this.authorId,
    required this.createdAt,
  });

  factory Post.fromMap(Map<String, dynamic> m) => Post(
        id: m['id'],
        title: m['title'] ?? '',
        body: m['body'] ?? '',
        imageUrl: m['image_url'],
        category: m['category'] ?? 'web',
        authorName: m['author_name'] ?? 'Anonymous',
        authorId: m['author_id'],
        createdAt: DateTime.tryParse(m['created_at'] ?? '') ?? DateTime.now(),
      );
}
