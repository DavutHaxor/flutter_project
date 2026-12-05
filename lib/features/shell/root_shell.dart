import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;

import '../../core/theme/app_colors.dart';
import '../auth/presentation/profile_tab.dart';
import '../follows/presentation/following_tab.dart';
import '../posts/presentation/news_tab.dart';
import 'nav_visibility.dart';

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

  /// Hides the bar after this long without touching or scrolling.
  static const _idle = Duration(seconds: 4);
  Timer? _idleTimer;

  @override
  void initState() {
    super.initState();
    navBarVisible.addListener(_refresh);
    _show();
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    navBarVisible.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  void _show() {
    navBarVisible.value = true;
    _idleTimer?.cancel();
    _idleTimer = Timer(_idle, _hide);
  }

  void _hide() {
    _idleTimer?.cancel();
    navBarVisible.value = false;
  }

  /// Scrolling down hides the bar, scrolling up brings it back.
  bool _onScroll(UserScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    if (n.direction == ScrollDirection.reverse) {
      _hide();
    } else if (n.direction == ScrollDirection.forward) {
      _show();
    }
    return false;
  }

  final _pages = const [NewsTab(), FollowingTab(), ProfileTab()];

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // System back: go to Home first, close the app only from Home.
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_index != 0) setState(() => _index = 0);
      },
      child: Scaffold(
        body: Stack(
          children: [
            NotificationListener<UserScrollNotification>(
              onNotification: _onScroll,
              child: IndexedStack(index: _index, children: _pages),
            ),
            // While hidden, a tap on the bottom edge brings the bar back.
            if (!navBarVisible.value)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 36 + MediaQuery.paddingOf(context).bottom,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: _show,
                ),
              ),
          ],
        ),
        extendBody: true,
        bottomNavigationBar: AnimatedSlide(
          offset: navBarVisible.value ? Offset.zero : const Offset(0, 1.4),
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          child: SafeArea(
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
                  setState(() => _index = i);
                  _show();
                },
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home_rounded),
                    label: 'Home',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.subscriptions_outlined),
                    selectedIcon: Icon(Icons.subscriptions_rounded),
                    label: 'Following',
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
      ),
    );
  }
}
