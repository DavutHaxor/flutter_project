import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

// ============================================================
// 👤 AUTHOR CHIP — avatar + name, tappable
// ============================================================
class AuthorChip extends StatelessWidget {
  final String name;
  final String? authorId;
  final VoidCallback? onTap;
  const AuthorChip({
    super.key,
    required this.name,
    this.authorId,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.indigo.withValues(alpha: 0.9),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24, width: 1.5),
            ),
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
