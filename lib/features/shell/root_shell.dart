import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../state/app_state.dart';
import '../auth/presentation/profile_tab.dart';
import '../categories/presentation/categories_tab.dart';
import '../posts/presentation/news_tab.dart';

// ============================================================
// 📱 ROOT SHELL
// ============================================================
class RootShell extends StatefulWidget {
  const RootShell({super.key});
  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  final _pages = const [
    NewsTab(),
    CategoriesTab(),
    ProfileTab(),
  ];

  @override
  void initState() {
    super.initState();
    appState.addListener(_refresh);
  }

  @override
  void dispose() {
    appState.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // System back: leave an open category first, then a non-News tab,
      // only closing the app from the News tab with nothing open.
      canPop: _index == 0 && appState.selectedCategory == null,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (appState.selectedCategory != null) {
          appState.selectCategory(null);
        } else if (_index != 0) {
          setState(() => _index = 0);
        }
      },
      child: Scaffold(
        body: IndexedStack(index: _index, children: _pages),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.95),
            border: Border(top: BorderSide(color: AppColors.slate200)),
          ),
          child: SafeArea(
            top: false,
            child: NavigationBar(
              height: 64,
              selectedIndex: _index,
              onDestinationSelected: (i) {
                appState.selectCategory(null);
                setState(() => _index = i);
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.article_outlined),
                  selectedIcon: Icon(Icons.article),
                  label: 'News',
                ),
                NavigationDestination(
                  icon: Icon(Icons.grid_view_outlined),
                  selectedIcon: Icon(Icons.grid_view),
                  label: 'Categories',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: 'Profile',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
