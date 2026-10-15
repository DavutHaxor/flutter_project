import 'package:flutter/material.dart';

import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'features/shell/root_shell.dart';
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
    appState.setPlatformBrightness(
      WidgetsBinding.instance.platformDispatcher.platformBrightness,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    appState.setPlatformBrightness(
      WidgetsBinding.instance.platformDispatcher.platformBrightness,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        AppColors.dark = appState.isDark;
        return MaterialApp(
          title: 'TechBlog',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(Brightness.light),
          darkTheme: buildAppTheme(Brightness.dark),
          themeMode: appState.themeMode,
          home: const RootShell(),
        );
      },
    );
  }
}
