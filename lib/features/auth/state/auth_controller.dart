import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show User;

import '../data/auth_repository.dart';

// ============================================================
// 🔐 AUTH CONTROLLER — session user, username and role
// ============================================================
class AuthController extends ChangeNotifier {
  AuthController({AuthRepository? repository})
      : _repo = repository ?? const AuthRepository();

  final AuthRepository _repo;

  User? user;
  String? username;
  String? role;

  bool get isLoggedIn => user != null;
  bool get isWriter => role == 'writer' || role == 'admin';
  bool get isAdmin => role == 'admin';

  /// Pulls the persisted session's user into state (called on startup).
  void syncCurrentUser() => setUser(_repo.currentUser);

  Future<void> signIn({required String email, required String password}) async {
    final res = await _repo.signIn(email: email, password: password);
    setUser(res.user);
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String username,
  }) async {
    final res = await _repo.signUp(
      email: email,
      password: password,
      username: username,
    );
    setUser(res.user);
  }

  Future<void> logout() async {
    await _repo.signOut();
    setUser(null);
  }

  Future<void> deleteAccount() async {
    await _repo.deleteAccount();
    await _repo.signOut();
    setUser(null);
  }

  void setUser(User? u) {
    user = u;
    username = u?.userMetadata?['username'] as String?;
    role = null;
    notifyListeners();
    if (u != null) loadProfile();
  }

  Future<void> loadProfile() async {
    final u = user;
    if (u == null) {
      username = null;
      role = null;
      notifyListeners();
      return;
    }
    final metaName = u.userMetadata?['username'] as String?;
    try {
      final profile = await _repo.fetchProfile(u.id);
      if (user?.id != u.id) return; // user changed while loading
      username = profile?.username ?? metaName;
      role = profile?.role ?? 'reader';
    } catch (_) {
      if (user?.id != u.id) return;
      username = metaName;
      role = 'reader';
    }
    notifyListeners();
  }
}
