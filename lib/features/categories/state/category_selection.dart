import 'package:flutter/foundation.dart';

// ============================================================
// 🧭 CATEGORY SELECTION — which category the Categories tab shows
// ============================================================
class CategorySelection extends ChangeNotifier {
  /// Currently open category (null = grid view).
  String? selected;

  void select(String? id) {
    if (selected == id) return;
    selected = id;
    notifyListeners();
  }
}
