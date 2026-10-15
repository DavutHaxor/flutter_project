import 'package:flutter/material.dart';

// ============================================================
// 🎨 THEME COLORS
// ============================================================
class AppColors {
  static const indigo = Color(0xFF4F46E5);

  // Toggled at build time from AppState.isDark.
  static bool dark = false;

  // Light palette.
  static const _lightSlate50 = Color(0xFFF8FAFC);
  static const _lightSlate100 = Color(0xFFF1F5F9);
  static const _lightSlate200 = Color(0xFFE2E8F0);
  static const _lightSlate400 = Color(0xFF94A3B8);
  static const _lightSlate600 = Color(0xFF475569);
  static const _lightSlate900 = Color(0xFF0F172A);
  static const _lightSurface = Color(0xFFFFFFFF);

  // Dark palette.
  static const _darkSlate50 = Color(0xFF0B1220);
  static const _darkSlate100 = Color(0xFF111827);
  static const _darkSlate200 = Color(0xFF1F2937);
  static const _darkSlate400 = Color(0xFF94A3B8);
  static const _darkSlate600 = Color(0xFFCBD5E1);
  static const _darkSlate900 = Color(0xFFF1F5F9);
  static const _darkSurface = Color(0xFF111827);

  static Color get slate50 => dark ? _darkSlate50 : _lightSlate50;
  static Color get slate100 => dark ? _darkSlate100 : _lightSlate100;
  static Color get slate200 => dark ? _darkSlate200 : _lightSlate200;
  static Color get slate400 => dark ? _darkSlate400 : _lightSlate400;
  static Color get slate600 => dark ? _darkSlate600 : _lightSlate600;
  static Color get slate900 => dark ? _darkSlate900 : _lightSlate900;
  static Color get surface => dark ? _darkSurface : _lightSurface;
}
