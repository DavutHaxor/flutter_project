import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'app_logo.dart';

// ============================================================
// 🔝 SHARED TOP BAR
// ============================================================
/// App bar used across the tabs. When [title] is null it renders the
/// TechBlog logo instead. The search action is shown only when
/// [onSearch] is provided.
PreferredSizeWidget techBlogTopBar({
  String? title,
  Widget? leading,
  VoidCallback? onSearch,
}) {
  return AppBar(
    toolbarHeight: 64,
    elevation: 0,
    scrolledUnderElevation: 0,
    backgroundColor: AppColors.slate50,
    foregroundColor: AppColors.slate900,
    leading: leading,
    titleSpacing: leading == null ? 20 : 0,
    title: title == null
        ? const AppLogo()
        : Text(
            title,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              color: AppColors.slate900,
            ),
          ),
    actions: [
      if (onSearch != null)
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Material(
            color: AppColors.surface,
            shape: CircleBorder(side: BorderSide(color: AppColors.slate200)),
            child: IconButton(
              tooltip: 'Search',
              icon: Icon(Icons.search_rounded, color: AppColors.slate900),
              onPressed: onSearch,
            ),
          ),
        ),
    ],
  );
}

/// Small section header: bold title + optional trailing text.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? trailing;
  const SectionHeader(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: AppColors.slate900,
            ),
          ),
          const Spacer(),
          if (trailing != null)
            Text(trailing!,
                style: TextStyle(fontSize: 12, color: AppColors.slate400)),
        ],
      ),
    );
  }
}
