import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../state/app_state.dart';
import '../domain/post_search.dart';
import '../models/post.dart';
import 'widgets/post_card.dart';

// ============================================================
// 🔎 SEARCH PAGE — filters the loaded posts live
// ============================================================
void openPostSearch(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const SearchPage()),
  );
}

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  /// Only the state this screen renders. (Theme changes rebuild the whole
  /// tree from TechBlogApp, so the theme is not listed here.)
  final Listenable _deps = Listenable.merge([
    appState.postsController,
  ]);

  final _controller = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _deps.addListener(_refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (appState.postsController.posts.isEmpty) appState.postsController.load();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _deps.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  void _clear() {
    _controller.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final hasQuery = _query.trim().isNotEmpty;
    final results = hasQuery ? searchPosts(appState.postsController.posts, _query) : <Post>[];

    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        foregroundColor: AppColors.slate900,
        titleSpacing: 0,
        title: TextField(
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: (value) => setState(() => _query = value),
          decoration: InputDecoration(
            hintText: 'Search posts, authors, categories',
            border: InputBorder.none,
            suffixIcon: hasQuery
                ? IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.close),
                    onPressed: _clear,
                  )
                : null,
          ),
        ),
      ),
      body: _body(hasQuery: hasQuery, results: results),
    );
  }

  Widget _body({required bool hasQuery, required List<Post> results}) {
    if (appState.postsController.loading && appState.postsController.posts.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!hasQuery) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.search, size: 56, color: AppColors.slate400),
              const SizedBox(height: 12),
              Text(
                'Search TechBlog',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: AppColors.slate900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Find posts by title, author, or category.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.slate400),
              ),
            ],
          ),
        ),
      );
    }

    if (results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'No posts match “${_query.trim()}”.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.slate400),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: results.length + 1,
      itemBuilder: (_, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              '${results.length} result${results.length == 1 ? '' : 's'}',
              style: TextStyle(fontSize: 12, color: AppColors.slate400),
            ),
          );
        }
        return PostListTile(post: results[i - 1]);
      },
    );
  }
}
