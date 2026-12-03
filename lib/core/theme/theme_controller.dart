import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_colors.dart';

// ============================================================
// 🎨 THEME CONTROLLER — System / Light / Dark, persisted
// ============================================================
/// Which owl animation plays at launch.
enum SplashStyle {
  /// The owl video knocks on the glass with its wing.
  knock,

  /// The owl pecks the glass and crumbles into falling pixels.
  pixels,
}

class ThemeController extends ChangeNotifier {
  static const _themeKey = 'theme_mode';
  static const _splashKey = 'splash_style';
  static const _seenKey = 'full_splash_seen';

  /// True only on the first launch after install: the launch animation
  /// then plays in full instead of leaving once the feed is ready.
  bool firstLaunch = false;

  ThemeMode themeMode = ThemeMode.system;
  SplashStyle splashStyle = SplashStyle.knock;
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
    firstLaunch = !(prefs.getBool(_seenKey) ?? false);
    if (firstLaunch) await prefs.setBool(_seenKey, true);
    splashStyle = SplashStyle.values.firstWhere(
      (v) => v.name == prefs.getString(_splashKey),
      orElse: () => SplashStyle.knock,
    );
    AppColors.dark = isDark;
    notifyListeners();
  }

  /// Persists the launch animation; takes effect on the next start.
  Future<void> setSplashStyle(SplashStyle style) async {
    if (splashStyle == style) return;
    splashStyle = style;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_splashKey, style.name);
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
