import 'package:supabase_flutter/supabase_flutter.dart';

// ============================================================
// 🔑 CONFIG
// ============================================================
// Values are injected at build time, never committed:
//   flutter run --dart-define-from-file=env/supabase.json
// Copy env/supabase.example.json -> env/supabase.json and fill it in.
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

/// Shared Supabase client, available after [initSupabase] runs.
final supabase = Supabase.instance.client;

/// Boots the Supabase SDK. Call once during app startup.
Future<void> initSupabase() {
  if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
    throw StateError(
      'Supabase config missing. Run with '
      '--dart-define-from-file=env/supabase.json '
      '(see env/supabase.example.json).',
    );
  }
  return Supabase.initialize(url: supabaseUrl, publishableKey: supabaseAnonKey);
}
