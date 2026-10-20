import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

// ============================================================
// 🔝 SHARED TOP BAR
// ============================================================
/// App bar used across the tabs. When [title] is null it renders the
/// TechBlog wordmark instead. The search action is shown only when
/// [onSearch] is provided.
PreferredSizeWidget techBlogTopBar({
  String? title,
  Widget? leading,
  VoidCallback? onSearch,
}) {
  return AppBar(
    elevation: 0,
    scrolledUnderElevation: 0.5,
    backgroundColor: AppColors.surface.withValues(alpha: 0.95),
    foregroundColor: AppColors.slate900,
    leading: leading,
    titleSpacing: leading == null ? 16 : 0,
    title: title == null
        ? RichText(
            text: TextSpan(
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.slate900),
              children: const [
                TextSpan(text: 'Tech'),
                TextSpan(
                    text: 'Blog', style: TextStyle(color: AppColors.indigo)),
              ],
            ),
          )
        : Text(title,
            style: const TextStyle(
                fontSize: 18, fontWeight: FontWeight.bold)),
    actions: [
      if (onSearch != null)
        IconButton(
          tooltip: 'Search',
          icon: const Icon(Icons.search),
          onPressed: onSearch,
        ),
    ],
  );
}
