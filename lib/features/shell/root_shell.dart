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
  /// Only the state this screen renders. (Theme changes rebuild the whole
  /// tree from TechBlogApp, so the theme is not listed here.)
  final Listenable _deps = Listenable.merge([
    appState.categorySelection,
  ]);

  int _index = 0;

  final _pages = const [
    NewsTab(),
    CategoriesTab(),
    ProfileTab(),
  ];

  @override
  void initState() {
    super.initState();
    _deps.addListener(_refresh);
  }

  @override
  void dispose() {
    _deps.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // System back: leave an open category first, then a non-News tab,
      // only closing the app from the News tab with nothing open.
      canPop: _index == 0 && appState.categorySelection.selected == null,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (appState.categorySelection.selected != null) {
          appState.categorySelection.select(null);
        } else if (_index != 0) {
          setState(() => _index = 0);
        }
      },
      child: Scaffold(
        body: IndexedStack(index: _index, children: _pages),
        extendBody: true,
        bottomNavigationBar: SafeArea(
          top: false,
          child: Container(
            margin: const EdgeInsets.fromLTRB(24, 0, 24, 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: AppColors.slate200),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: NavigationBar(
              height: 66,
              selectedIndex: _index,
              onDestinationSelected: (i) {
                appState.categorySelection.select(null);
                setState(() => _index = i);
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Icons.explore_outlined),
                  selectedIcon: Icon(Icons.explore_rounded),
                  label: 'Explore',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded),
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
