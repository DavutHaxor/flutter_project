import 'package:flutter_test/flutter_test.dart';

import 'package:techblog/features/posts/domain/post_search.dart';
import 'package:techblog/features/posts/models/favorite_author.dart';
import 'package:techblog/features/posts/models/post.dart';

Post _post({
  required String id,
  required String title,
  required String body,
  required String category,
  required String authorName,
}) =>
    Post(
      id: id,
      title: title,
      body: body,
      category: category,
      authorName: authorName,
      createdAt: DateTime(2026, 1, 1),
    );

void main() {
  final posts = [
    _post(
      id: '1',
      title: 'Flutter 101',
      body: 'Widgets and state management',
      category: 'mobile',
      authorName: 'Ada Lovelace',
    ),
    _post(
      id: '2',
      title: 'Securing APIs',
      body: 'Auth tokens and rate limits',
      category: 'security',
      authorName: 'Grace Hopper',
    ),
    _post(
      id: '3',
      title: 'Postgres tips',
      body: 'Indexes and query plans',
      category: 'devops',
      authorName: 'Linus Torvalds',
    ),
  ];

  group('searchPosts', () {
    test('returns nothing for an empty query', () {
      expect(searchPosts(posts, ''), isEmpty);
      expect(searchPosts(posts, '   '), isEmpty);
    });

    test('matches the title case-insensitively', () {
      expect(searchPosts(posts, 'flutter').single.id, '1');
    });

    test('matches the body', () {
      expect(searchPosts(posts, 'RATE LIMITS').single.id, '2');
    });

    test('matches the author name', () {
      expect(searchPosts(posts, 'hopper').single.id, '2');
    });

    test('matches both the category id and display name', () {
      expect(searchPosts(posts, 'devops').single.id, '3');
      expect(searchPosts(posts, 'DevOps').single.id, '3');
    });

    test('returns all matching posts', () {
      expect(searchPosts(posts, 'and').length, 3);
    });
  });

  test('FavoriteAuthor survives a JSON round-trip', () {
    const author = FavoriteAuthor(id: 'author-1', name: 'Ada Lovelace');
    final restored = FavoriteAuthor.fromJson(author.toJson());

    expect(restored.id, 'author-1');
    expect(restored.name, 'Ada Lovelace');
  });
}
