import 'package:supabase_flutter/supabase_flutter.dart';

// ============================================================
// 🔑 CONFIG
// ============================================================
const supabaseUrl = 'https://pyqstbmpnzfysjprmcvw.supabase.co';
const supabaseAnonKey = 'sb_publishable_kVbfDPg44jnNd7PO50UcPg_BYVGJxOB';

/// Shared Supabase client, available after [initSupabase] runs.
final supabase = Supabase.instance.client;

/// Boots the Supabase SDK. Call once during app startup.
Future<void> initSupabase() =>
    Supabase.initialize(url: supabaseUrl, publishableKey: supabaseAnonKey);
