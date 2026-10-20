import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_top_bar.dart';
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
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.4,
      ),
      itemCount: categories.length,
      itemBuilder: (_, i) {
        final c = categories[i];
        final count =
            appState.posts.where((p) => p.category == c.id).length;
        return GestureDetector(
          onTap: () => appState.selectCategory(c.id),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.emoji, style: const TextStyle(fontSize: 28)),
                const Spacer(),
                Text(c.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14)),
                Text('$count posts',
                    style: TextStyle(
                        fontSize: 11, color: AppColors.slate400)),
              ],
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
      return Center(
        child: Text('No posts in this category yet.',
            style: TextStyle(color: AppColors.slate400)),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: filtered.length,
      itemBuilder: (_, i) => PostCard(post: filtered[i]),
    );
  }
}
