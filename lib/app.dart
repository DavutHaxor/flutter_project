import 'package:flutter/material.dart';

import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'features/shell/root_shell.dart';
import 'features/splash/splash_gate.dart';
import 'state/app_state.dart';

// ============================================================
// 🚀 APP ROOT
// ============================================================
class TechBlogApp extends StatefulWidget {
  const TechBlogApp({super.key});

  @override
  State<TechBlogApp> createState() => _TechBlogAppState();
}

class _TechBlogAppState extends State<TechBlogApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    appState.theme.addListener(_onThemeChanged);
    appState.theme.setPlatformBrightness(
      WidgetsBinding.instance.platformDispatcher.platformBrightness,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    appState.theme.removeListener(_onThemeChanged);
    super.dispose();
  }

  /// Widgets read colors from the static [AppColors] palette, and `const`
  /// widgets are skipped on a normal rebuild, so they would keep stale colors.
  /// On a theme change mark every element dirty once (state is preserved).
  void _onThemeChanged() {
    AppColors.dark = appState.theme.isDark;
    void markAll(Element e) {
      e.markNeedsBuild();
      e.visitChildren(markAll);
    }

    (context as Element).visitChildren(markAll);
  }

  @override
  void didChangePlatformBrightness() {
    appState.theme.setPlatformBrightness(
      WidgetsBinding.instance.platformDispatcher.platformBrightness,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState.theme,
      builder: (context, _) {
        AppColors.dark = appState.theme.isDark;
        return MaterialApp(
          title: 'TechBlog',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(Brightness.light),
          darkTheme: buildAppTheme(Brightness.dark),
          themeMode: appState.theme.themeMode,
          home: SplashGate(
            // Read once: a change in Profile applies on the next launch.
            style: appState.theme.splashStyle,
            // First launch after install: the whole animation. After that
            // it leaves as soon as the first feed load is done.
            readySignal:
                appState.theme.firstLaunch ? null : appState.postsController,
            isReady: () => !appState.postsController.loading,
            child: const RootShell(),
          ),
        );
      },
    );
  }
}
