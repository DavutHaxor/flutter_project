import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';

// ============================================================
// 🔐 AUTH REPOSITORY — Supabase auth & profiles
// ============================================================

/// A user's profile row (subset we care about).
class UserProfile {
  final String? username;
  final String role;
  const UserProfile({this.username, this.role = 'reader'});
}

/// Wraps every auth/profile call so UI and state never touch Supabase directly.
class AuthRepository {
  const AuthRepository();

  User? get currentUser => supabase.auth.currentUser;

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) =>
      supabase.auth.signInWithPassword(email: email, password: password);

  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String username,
  }) =>
      supabase.auth.signUp(
        email: email,
        password: password,
        data: {'username': username},
      );

  Future<void> signOut() async {
    await supabase.auth.signOut();
  }

  Future<void> deleteAccount() async {
    await supabase.rpc('delete_user');
  }

  Future<UserProfile?> fetchProfile(String userId) async {
    final data = await supabase
        .from('profiles')
        .select('username, role')
        .eq('id', userId)
        .maybeSingle();
    if (data == null) return null;
    return UserProfile(
      username: data['username'] as String?,
      role: (data['role'] as String?) ?? 'reader',
    );
  }
}
