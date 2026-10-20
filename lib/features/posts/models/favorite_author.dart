// ============================================================
// ⭐ FAVORITE AUTHOR MODEL
// ============================================================
/// An author the signed-in user has bookmarked from their profile page.
class FavoriteAuthor {
  final String id;
  final String name;

  const FavoriteAuthor({required this.id, required this.name});

  factory FavoriteAuthor.fromJson(Map<String, dynamic> json) => FavoriteAuthor(
        id: json['id'] as String,
        name: (json['name'] as String?) ?? 'Anonymous',
      );

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}
