import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/favorite_author.dart';

// ============================================================
// ⭐ FAVORITES CONTROLLER — bookmarked authors, stored per account
// ============================================================
class FavoritesController extends ChangeNotifier {
  static const _prefix = 'favorite_authors_';

  List<FavoriteAuthor> favoriteAuthors = [];
  String? _userId;

  String _key(String userId) => '$_prefix$userId';

  bool isFavorite(String authorId) =>
      favoriteAuthors.any((a) => a.id == authorId);

  /// Switches to [userId] (null = signed out) and loads their favorites.
  Future<void> setUser(String? userId) async {
    _userId = userId;
    favoriteAuthors = [];
    notifyListeners();
    if (userId == null) return;

    List<FavoriteAuthor> loaded;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key(userId));
      loaded = (raw == null || raw.isEmpty)
          ? []
          : (jsonDecode(raw) as List<dynamic>)
              .map((e) => FavoriteAuthor.fromJson(
                    Map<String, dynamic>.from(e as Map),
                  ))
              .toList();
    } catch (_) {
      loaded = [];
    }
    if (_userId != userId) return; // user changed while loading
    favoriteAuthors = loaded;
    notifyListeners();
  }

  /// Adds or removes an author from the current user's favorites.
  Future<void> toggle({
    required String authorId,
    required String authorName,
  }) async {
    final userId = _userId;
    if (userId == null || authorId == userId) return;

    if (isFavorite(authorId)) {
      favoriteAuthors.removeWhere((a) => a.id == authorId);
    } else {
      favoriteAuthors.insert(0, FavoriteAuthor(id: authorId, name: authorName));
    }
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key(userId),
      jsonEncode(favoriteAuthors.map((a) => a.toJson()).toList()),
    );
  }
}
