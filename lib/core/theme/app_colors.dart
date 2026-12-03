import 'package:flutter/material.dart';

// ============================================================
// 🎨 THEME COLORS — editorial "ink + violet" palette
// ============================================================
class AppColors {
  /// Brand accent (kept under the old name so existing code keeps working).
  static const indigo = Color(0xFF6C5CE7);
  static const accent2 = Color(0xFFFF7A59); // warm coral for highlights
  static const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF7B6CFF), Color(0xFF5A48E0)],
  );

  // Toggled at build time from AppState.isDark.
  static bool dark = false;

  // Light palette (warm paper + ink).
  static const _lightSlate50 = Color(0xFFF6F5F2);
  static const _lightSlate100 = Color(0xFFEFEDE8);
  static const _lightSlate200 = Color(0xFFE3E0D9);
  static const _lightSlate400 = Color(0xFF9A968E);
  static const _lightSlate600 = Color(0xFF55524C);
  static const _lightSlate900 = Color(0xFF16151A);
  static const _lightSurface = Color(0xFFFFFFFF);

  // Dark palette.
  static const _darkSlate50 = Color(0xFF0E0E12);
  static const _darkSlate100 = Color(0xFF17171D);
  static const _darkSlate200 = Color(0xFF26262E);
  static const _darkSlate400 = Color(0xFF8C8A95);
  static const _darkSlate600 = Color(0xFFC9C7D1);
  static const _darkSlate900 = Color(0xFFF4F3F8);
  static const _darkSurface = Color(0xFF18181F);

  static Color get slate50 => dark ? _darkSlate50 : _lightSlate50;
  static Color get slate100 => dark ? _darkSlate100 : _lightSlate100;
  static Color get slate200 => dark ? _darkSlate200 : _lightSlate200;
  static Color get slate400 => dark ? _darkSlate400 : _lightSlate400;
  static Color get slate600 => dark ? _darkSlate600 : _lightSlate600;
  static Color get slate900 => dark ? _darkSlate900 : _lightSlate900;
  static Color get surface => dark ? _darkSurface : _lightSurface;

  /// One tint per category, used for tiles and tags.
  static const _categoryColors = {
    'ai': Color(0xFF6C5CE7),
    'mobile': Color(0xFF00B894),
    'web': Color(0xFF0984E3),
    'security': Color(0xFFE17055),
    'hardware': Color(0xFF636E72),
    'startups': Color(0xFFFD9644),
    'opensource': Color(0xFF20BF6B),
    'devops': Color(0xFFE84393),
  };

  static Color category(String id) => _categoryColors[id] ?? indigo;
}
