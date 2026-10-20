import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../../../state/app_state.dart';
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
  @override
  void initState() {
    super.initState();
    appState.addListener(_refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (appState.posts.isEmpty) appState.loadPosts();
      appState.syncCurrentUser();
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
    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: techBlogTopBar(
        onSearch: () => openPostSearch(context),
      ),
      floatingActionButton: appState.isWriter
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.indigo,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const WritePostPage()),
              ),
              icon: const Icon(Icons.edit, color: Colors.white),
              label: const Text('Write',
                  style: TextStyle(color: Colors.white)),
            )
          : null,
      body: appState.loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: appState.loadPosts,
              child: appState.posts.isEmpty
                  ? ListView(
                      children: [
                        const SizedBox(height: 200),
                        Center(
                          child: Text('No posts yet.',
                              style: TextStyle(color: AppColors.slate400)),
                        ),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(14),
                      itemCount: appState.posts.length,
                      itemBuilder: (_, i) =>
                          PostCard(post: appState.posts[i]),
                    ),
            ),
    );
  }
}
