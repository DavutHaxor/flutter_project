import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Builds the Material 3 theme for a given [brightness]. The brand color and
/// all palette lookups come from [AppColors], which is kept in sync with the
/// active [ThemeMode] by `AppState`.
ThemeData buildAppTheme(Brightness brightness) => ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: AppColors.slate50,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.indigo,
        brightness: brightness,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.slate900,
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: AppColors.indigo.withValues(alpha: 0.16),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected)
                ? AppColors.indigo
                : AppColors.slate400,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: states.contains(WidgetState.selected)
                ? AppColors.indigo
                : AppColors.slate400,
          ),
        ),
      ),
      fontFamily: 'Roboto',
    );
