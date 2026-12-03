// Unit tests for the app's theme handling.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:techblog/core/theme/app_colors.dart';
import 'package:techblog/core/theme/theme_controller.dart';

void main() {
  group('AppColors', () {
    tearDown(() => AppColors.dark = false);

    test('exposes distinct light and dark palettes', () {
      AppColors.dark = false;
      final lightBackground = AppColors.slate50;
      final lightSurface = AppColors.surface;

      AppColors.dark = true;
      expect(AppColors.slate50, isNot(equals(lightBackground)));
      expect(AppColors.surface, isNot(equals(lightSurface)));
    });

    test('brand color is constant across themes', () {
      AppColors.dark = false;
      final light = AppColors.indigo;
      AppColors.dark = true;
      expect(AppColors.indigo, equals(light));
    });
  });

  group('ThemeController.themeMode', () {
    test('light and dark are explicit; system falls back to brightness', () {
      final state = ThemeController();

      state.themeMode = ThemeMode.light;
      expect(state.isDark, isFalse);

      state.themeMode = ThemeMode.dark;
      expect(state.isDark, isTrue);

      state.themeMode = ThemeMode.system;
      expect(state.isDark, isFalse); // platform defaults to light in tests
    });
  });
}
