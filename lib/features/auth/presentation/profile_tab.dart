import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../../../state/app_state.dart';
import '../../follows/presentation/follow_button.dart';
import '../../posts/models/favorite_author.dart';
import '../../posts/presentation/author_profile_page.dart';
import '../../posts/presentation/search_page.dart';
import '../../posts/presentation/widgets/post_card.dart';

// ============================================================
// 👤 PROFILE TAB
// ============================================================
class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});
  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  /// Only the state this screen renders. (Theme changes rebuild the whole
  /// tree from TechBlogApp, so the theme is not listed here.)
  final Listenable _deps = Listenable.merge([
    appState.auth,
    appState.postsController,
    appState.votes,
    appState.bookmarks,
    appState.follows,
  ]);

  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _msg;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    _deps.addListener(_refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      appState.auth.syncCurrentUser();
    });
  }

  @override
  void dispose() {
    _deps.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  Future<void> _signIn() async {
    try {
      await appState.auth.signIn(
        email: _email.text.trim(),
        password: _password.text.trim(),
      );
      setState(() {
        _msg = null;
        _isError = false;
      });
    } on AuthException catch (e) {
      setState(() {
        _msg = e.message;
        _isError = true;
      });
    }
  }

  Future<void> _signUp() async {
    if (_username.text.trim().isEmpty) {
      setState(() {
        _msg = 'Pick a username.';
        _isError = true;
      });
      return;
    }
    try {
      await appState.auth.signUp(
        email: _email.text.trim(),
        password: _password.text.trim(),
        username: _username.text.trim(),
      );
      setState(() {
        _msg = 'Account created!';
        _isError = false;
      });
    } on AuthException catch (e) {
      setState(() {
        _msg = e.message;
        _isError = true;
      });
    }
  }

  Future<void> _logout() async {
    await appState.auth.logout();
    setState(() {
      _msg = null;
      _isError = false;
    });
  }

  Future<void> _deleteAccount() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text(
            'This will permanently delete your account, posts, votes and saved posts.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete',
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await appState.auth.deleteAccount();
      setState(() {
        _msg = 'Account deleted.';
        _isError = false;
      });
    } catch (e) {
      setState(() {
        _msg = 'Failed: $e';
        _isError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: techBlogTopBar(
        title: 'Profile',
        onSearch: () => openPostSearch(context),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.brightness_6,
                          size: 18, color: AppColors.indigo),
                      const SizedBox(width: 8),
                      Text('Appearance',
                          style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: AppColors.slate900)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                          value: ThemeMode.system, label: Text('System')),
                      ButtonSegment(
                          value: ThemeMode.light, label: Text('Light')),
                      ButtonSegment(
                          value: ThemeMode.dark, label: Text('Dark')),
                    ],
                    selected: {appState.theme.themeMode},
                    showSelectedIcon: false,
                    onSelectionChanged: (selection) =>
                        appState.theme.setThemeMode(selection.first),
                  ),
                  const SizedBox(height: 12),
                  Text('Launch animation',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.slate400)),
                  const SizedBox(height: 6),
                  SegmentedButton<SplashStyle>(
                    segments: const [
                      ButtonSegment(
                          value: SplashStyle.knock, label: Text('🦉 Knock')),
                      ButtonSegment(
                          value: SplashStyle.pixels, label: Text('👾 Pixels')),
                    ],
                    selected: {appState.theme.splashStyle},
                    showSelectedIcon: false,
                    onSelectionChanged: (selection) =>
                        appState.theme.setSplashStyle(selection.first),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: appState.auth.user == null ? _signedOut() : _signedIn(),
          ),
        ],
      ),
    );
  }

  Widget _signedOut() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Welcome',
                  style:
                      TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(
                'Sign in to like posts and follow authors.',
                style: TextStyle(fontSize: 13, color: AppColors.slate600),
              ),
              const SizedBox(height: 20),
              _field('Username', _username, hint: 'techlover'),
              _field('Email', _email, keyboard: TextInputType.emailAddress),
              _field('Password', _password, obscure: true),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.indigo,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _signIn,
                  child: const Text('Sign In'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _signUp,
                  child: const Text('Create Account'),
                ),
              ),
              if (_msg != null) ...[
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    _msg!,
                    style: TextStyle(
                      fontSize: 13,
                      color: _isError ? Colors.red : Colors.green,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _signedIn() {
    final byId = {for (final p in appState.postsController.posts) p.id: p};
    // Saved keeps bookmark order (newest first); upvoted keeps feed order.
    final saved = [
      for (final id in appState.bookmarks.savedIds)
        if (byId[id] != null) byId[id]!,
    ];
    final upvoted = appState.votes.upvotedIds.toSet();
    final liked = appState.postsController.posts
        .where((p) => upvoted.contains(p.id))
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.indigo.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  (appState.auth.username ?? 'U')[0].toUpperCase(),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.indigo,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appState.auth.username ?? 'user',
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 15),
                    ),
                    Text(
                      appState.auth.user?.email ?? '',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12, color: AppColors.slate400),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: appState.auth.isWriter
                            ? AppColors.indigo.withValues(alpha: 0.12)
                            : AppColors.slate200,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        appState.auth.role ?? 'reader',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: appState.auth.isWriter
                              ? AppColors.indigo
                              : AppColors.slate600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: _logout,
                child: const Text('Logout',
                    style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),
        Text('🔖 Saved (${saved.length})',
            style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        if (saved.isEmpty)
          Text('Tap the bookmark on any post to save it for later.',
              style: TextStyle(fontSize: 13, color: AppColors.slate400))
        else
          ...saved.map((p) => PostListTile(post: p)),

        const SizedBox(height: 24),
        Text('⬆️ Upvoted (${liked.length})',
            style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        if (liked.isEmpty)
          Text('No upvoted posts yet.',
              style: TextStyle(fontSize: 13, color: AppColors.slate400))
        else
          ...liked.map((p) => PostListTile(post: p)),

        const SizedBox(height: 24),
        Text(
          '🔔 Following (${appState.follows.following.length})',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        if (appState.follows.following.isEmpty)
          Text('You are not following anyone yet.',
              style: TextStyle(fontSize: 13, color: AppColors.slate400))
        else
          ...appState.follows.following.map(_followedAuthorTile),

        const SizedBox(height: 24),
        // delete account
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
          ),
          child: ListTile(
            leading:
                const Icon(Icons.delete_forever, color: Colors.red),
            title: const Text('Delete Account',
                style: TextStyle(
                    color: Colors.red, fontWeight: FontWeight.w600)),
            subtitle: const Text(
                'Permanently remove your account and data',
                style: TextStyle(fontSize: 11)),
            onTap: _deleteAccount,
          ),
        ),
      ],
    );
  }

  Widget _followedAuthorTile(FavoriteAuthor author) {
    final postCount =
        appState.postsController.posts.where((p) => p.authorId == author.id).length;
    final initial =
        author.name.trim().isEmpty ? '?' : author.name.trim()[0].toUpperCase();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.slate200),
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AuthorProfilePage(
              authorId: author.id,
              authorName: author.name,
            ),
          ),
        ),
        leading: CircleAvatar(
          backgroundColor: AppColors.indigo.withValues(alpha: 0.12),
          child: Text(
            initial,
            style: const TextStyle(
              color: AppColors.indigo,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          author.name,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        subtitle: Text(
          '$postCount post${postCount == 1 ? '' : 's'}',
          style: TextStyle(fontSize: 11, color: AppColors.slate400),
        ),
        trailing: FollowButton(
          authorId: author.id,
          authorName: author.name,
          compact: true,
        ),
      ),
    );
  }

  Widget _field(String label, TextEditingController c,
      {String? hint, bool obscure = false, TextInputType? keyboard}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 12,
                  color: AppColors.slate600,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          TextField(
            controller: c,
            obscureText: obscure,
            keyboardType: keyboard,
            decoration: InputDecoration(
              hintText: hint,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.slate200),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.slate200),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.indigo),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
