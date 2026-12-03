import 'package:flutter/material.dart';

import 'app.dart';
import 'core/config/supabase_config.dart';
import 'state/app_state.dart';

// ============================================================
// 🏁 ENTRY POINT
// ============================================================
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initSupabase();
  await appState.theme.init();
  runApp(const TechBlogApp());
}
