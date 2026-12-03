import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_colors.dart';

// ============================================================
// 🎨 THEME CONTROLLER — System / Light / Dark, persisted
// ============================================================
class ThemeController extends ChangeNotifier {
  static const _themeKey = 'theme_mode';

  ThemeMode themeMode = ThemeMode.system;
  bool _platformDark = false;

  /// Effective dark state: an explicit Light/Dark choice wins, otherwise
  /// the current platform (system) brightness decides.
  bool get isDark =>
      themeMode == ThemeMode.dark ||
      (themeMode == ThemeMode.system && _platformDark);

  /// Loads the persisted theme choice. Called once during startup.
  Future<void> init() async {
    _platformDark =
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark;
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_themeKey);
    if (saved != null) {
      themeMode = ThemeMode.values.firstWhere(
        (m) => m.name == saved,
        orElse: () => ThemeMode.system,
      );
    }
    AppColors.dark = isDark;
    notifyListeners();
  }

  /// Applies and persists a theme choice.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (themeMode == mode) return;
    themeMode = mode;
    AppColors.dark = isDark;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode.name);
  }

  /// Keeps the effective theme in sync with system brightness changes.
  void setPlatformBrightness(Brightness brightness) {
    final platformDark = brightness == Brightness.dark;
    if (_platformDark == platformDark) return;
    _platformDark = platformDark;
    AppColors.dark = isDark;
    notifyListeners();
  }
}
