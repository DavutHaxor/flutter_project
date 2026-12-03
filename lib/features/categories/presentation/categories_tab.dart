import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../../../core/widgets/owl_mascot.dart';
import '../../../state/app_state.dart';
import '../../posts/presentation/search_page.dart';
import '../../posts/presentation/widgets/post_card.dart';
import '../models/category.dart';

// ============================================================
// 🗂 CATEGORIES TAB
// ============================================================
class CategoriesTab extends StatefulWidget {
  const CategoriesTab({super.key});
  @override
  State<CategoriesTab> createState() => _CategoriesTabState();
}

class _CategoriesTabState extends State<CategoriesTab> {
  @override
  void initState() {
    super.initState();
    appState.addListener(_refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (appState.posts.isEmpty) appState.loadPosts();
    });
  }

  @override
  void dispose() {
    appState.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final selected = appState.selectedCategory;
    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: techBlogTopBar(
        title: selected == null
            ? 'Categories'
            : categories.firstWhere((c) => c.id == selected).name,
        leading: selected != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => appState.selectCategory(null),
              )
            : null,
        onSearch: () => openPostSearch(context),
      ),
      body: selected == null ? _categoriesGrid() : _categoryPosts(),
    );
  }

  Widget _categoriesGrid() {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 1.05,
      ),
      itemCount: categories.length,
      itemBuilder: (_, i) {
        final c = categories[i];
        final color = AppColors.category(c.id);
        final count =
            appState.posts.where((p) => p.category == c.id).length;
        return Material(
          color: color.withValues(alpha: AppColors.dark ? 0.22 : 0.12),
          borderRadius: BorderRadius.circular(26),
          child: InkWell(
            borderRadius: BorderRadius.circular(26),
            onTap: () => appState.selectCategory(c.id),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(c.emoji,
                            style: const TextStyle(fontSize: 24)),
                      ),
                      const Spacer(),
                      Icon(Icons.arrow_outward_rounded,
                          size: 20, color: color),
                    ],
                  ),
                  const Spacer(),
                  Text(c.name,
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          letterSpacing: -0.3,
                          color: AppColors.slate900)),
                  const SizedBox(height: 2),
                  Text('$count ${count == 1 ? 'story' : 'stories'}',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: color)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _categoryPosts() {
    final filtered = appState.posts
        .where((p) => p.category == appState.selectedCategory)
        .toList();
    if (filtered.isEmpty) {
      return const Center(
        child: OwlEmptyState('No posts in this category yet.'),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
      itemCount: filtered.length,
      itemBuilder: (_, i) => i == 0
          ? PostCard(post: filtered[i])
          : PostListTile(post: filtered[i]),
    );
  }
}
