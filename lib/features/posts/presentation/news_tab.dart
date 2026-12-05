import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../../../core/widgets/owl_mascot.dart';
import '../../../state/app_state.dart';
import '../../shell/nav_visibility.dart';
import '../../categories/models/category.dart';
import 'search_page.dart';
import 'widgets/post_card.dart';
import 'write_post_page.dart';

// ============================================================
// 📰 NEWS TAB — 1 column big cards
// ============================================================
class NewsTab extends StatefulWidget {
  const NewsTab({super.key});
  @override
  State<NewsTab> createState() => _NewsTabState();
}

class _NewsTabState extends State<NewsTab> {
  /// Only the state this screen renders. (Theme changes rebuild the whole
  /// tree from TechBlogApp, so the theme is not listed here.)
  final Listenable _deps = Listenable.merge([
    appState.auth,
    appState.postsController,
  ]);

  @override
  void initState() {
    super.initState();
    _deps.addListener(_refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (appState.postsController.posts.isEmpty) {
        appState.postsController.load();
      }
      appState.auth.syncCurrentUser();
    });
  }

  @override
  void dispose() {
    _deps.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  String? _filter; // local category filter for the feed

  @override
  Widget build(BuildContext context) {
    final posts = _filter == null
        ? appState.postsController.posts
        : appState.postsController.posts
              .where((p) => p.category == _filter)
              .toList();

    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: techBlogTopBar(onSearch: () => openPostSearch(context)),
      // Stays above the floating bottom bar; drops down when it hides.
      floatingActionButton: appState.auth.isWriter
          ? ValueListenableBuilder<bool>(
              valueListenable: navBarVisible,
              builder: (context, visible, fab) => AnimatedPadding(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                padding: EdgeInsets.only(bottom: visible ? navBarOverlap : 0),
                child: fab,
              ),
              child: FloatingActionButton.extended(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const WritePostPage()),
                ),
                icon: const Icon(Icons.edit_rounded),
                label: const Text(
                  'Write',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            )
          : null,
      body: appState.postsController.loading
          ? const Center(
              child: OwlEmptyState('Byte is fetching the latest stories…'),
            )
          : RefreshIndicator(
              onRefresh: appState.postsController.load,
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(child: _greeting()),
                  SliverToBoxAdapter(child: _chips()),
                  if (posts.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: const Center(
                        child: OwlEmptyState(
                          'No stories here yet.\nByte is keeping watch! 🦉',
                        ),
                      ),
                    )
                  else ...[
                    const SliverToBoxAdapter(child: SectionHeader('Featured')),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      sliver: SliverToBoxAdapter(
                        child: PostCard(post: posts.first),
                      ),
                    ),
                    if (posts.length > 1)
                      SliverToBoxAdapter(
                        child: SectionHeader(
                          'Latest',
                          trailing: '${posts.length - 1} stories',
                        ),
                      ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                      sliver: SliverList.builder(
                        itemCount: posts.length - 1,
                        itemBuilder: (_, i) => PostListTile(post: posts[i + 1]),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _greeting() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            DateFormat('EEEE, MMMM d').format(DateTime.now()).toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
              color: AppColors.slate400,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  'Discover what\'s new\nin tech today',
                  style: TextStyle(
                    fontSize: 28,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                    color: AppColors.slate900,
                  ),
                ),
              ),
              const OwlMascot(size: 72),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chips() {
    Widget chip(String? id, String label) {
      final selected = _filter == id;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          showCheckmark: false,
          labelStyle: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: selected ? AppColors.slate50 : AppColors.slate600,
          ),
          onSelected: (_) => setState(() => _filter = id),
        ),
      );
    }

    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          chip(null, 'All'),
          for (final c in categories) chip(c.id, c.name),
        ],
      ),
    );
  }
}
