import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ============================================================
// 🔑 CONFIG
// ============================================================
const supabaseUrl = 'https://pyqstbmpnzfysjprmcvw.supabase.co';
const supabaseAnonKey = 'sb_publishable_kVbfDPg44jnNd7PO50UcPg_BYVGJxOB';

final supabase = Supabase.instance.client;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseAnonKey);
  await appState.initTheme();
  runApp(const TechBlogApp());
}

// ============================================================
// 🎨 THEME
// ============================================================
class AppColors {
  static const indigo = Color(0xFF4F46E5);

  // Toggled at build time from AppState.isDark.
  static bool dark = false;

  // Light palette.
  static const _lightSlate50 = Color(0xFFF8FAFC);
  static const _lightSlate100 = Color(0xFFF1F5F9);
  static const _lightSlate200 = Color(0xFFE2E8F0);
  static const _lightSlate400 = Color(0xFF94A3B8);
  static const _lightSlate600 = Color(0xFF475569);
  static const _lightSlate900 = Color(0xFF0F172A);
  static const _lightSurface = Color(0xFFFFFFFF);

  // Dark palette.
  static const _darkSlate50 = Color(0xFF0B1220);
  static const _darkSlate100 = Color(0xFF111827);
  static const _darkSlate200 = Color(0xFF1F2937);
  static const _darkSlate400 = Color(0xFF94A3B8);
  static const _darkSlate600 = Color(0xFFCBD5E1);
  static const _darkSlate900 = Color(0xFFF1F5F9);
  static const _darkSurface = Color(0xFF111827);

  static Color get slate50 => dark ? _darkSlate50 : _lightSlate50;
  static Color get slate100 => dark ? _darkSlate100 : _lightSlate100;
  static Color get slate200 => dark ? _darkSlate200 : _lightSlate200;
  static Color get slate400 => dark ? _darkSlate400 : _lightSlate400;
  static Color get slate600 => dark ? _darkSlate600 : _lightSlate600;
  static Color get slate900 => dark ? _darkSlate900 : _lightSlate900;
  static Color get surface => dark ? _darkSurface : _lightSurface;
}

/// Physical pixel width to decode/cache banner images at, so we don't keep
/// full-resolution bitmaps in memory while scrolling the feed.
int bannerCacheWidth(BuildContext context) {
  final media = MediaQuery.of(context);
  return (media.size.width * media.devicePixelRatio).round();
}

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

  ThemeData _theme(Brightness brightness) => ThemeData(
        useMaterial3: true,
        brightness: brightness,
        scaffoldBackgroundColor: AppColors.slate50,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.indigo,
          brightness: brightness,
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.slate900,
          elevation: 0,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          indicatorColor: AppColors.indigo.withValues(alpha: 0.16),
          iconTheme: WidgetStateProperty.resolveWith(
            (states) => IconThemeData(
              size: 24,
              color: states.contains(WidgetState.selected)
                  ? AppColors.indigo
                  : AppColors.slate400,
            ),
          ),
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: states.contains(WidgetState.selected)
                  ? AppColors.indigo
                  : AppColors.slate400,
            ),
          ),
        ),
        fontFamily: 'Roboto',
      );

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        AppColors.dark = appState.isDark;
        return MaterialApp(
          title: 'TechBlog',
          debugShowCheckedModeBanner: false,
          theme: _theme(Brightness.light),
          darkTheme: _theme(Brightness.dark),
          themeMode: appState.themeMode,
          home: const RootShell(),
        );
      },
    );
  }
}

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

  final _pages = const [
    NewsTab(),
    CategoriesTab(),
    ProfileTab(),
  ];

  @override
  void initState() {
    super.initState();
    appState.addListener(_refresh);
  }

  @override
  void dispose() {
    appState.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // System back: leave an open category first, then a non-News tab,
      // only closing the app from the News tab with nothing open.
      canPop: _index == 0 && appState.selectedCategory == null,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (appState.selectedCategory != null) {
          appState.selectCategory(null);
        } else if (_index != 0) {
          setState(() => _index = 0);
        }
      },
      child: Scaffold(
        body: IndexedStack(index: _index, children: _pages),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.95),
            border: Border(top: BorderSide(color: AppColors.slate200)),
          ),
          child: SafeArea(
            top: false,
            child: NavigationBar(
              height: 64,
              selectedIndex: _index,
              onDestinationSelected: (i) {
                appState.selectCategory(null);
                setState(() => _index = i);
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.article_outlined),
                  selectedIcon: Icon(Icons.article),
                  label: 'News',
                ),
                NavigationDestination(
                  icon: Icon(Icons.grid_view_outlined),
                  selectedIcon: Icon(Icons.grid_view),
                  label: 'Categories',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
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

// ============================================================
// 📦 MODELS
// ============================================================
class Post {
  final String id;
  final String title;
  final String body;
  final String? imageUrl;
  final String category;
  final String authorName;
  final String? authorId;
  final DateTime createdAt;

  Post({
    required this.id,
    required this.title,
    required this.body,
    this.imageUrl,
    required this.category,
    required this.authorName,
    this.authorId,
    required this.createdAt,
  });

  factory Post.fromMap(Map<String, dynamic> m) => Post(
        id: m['id'],
        title: m['title'] ?? '',
        body: m['body'] ?? '',
        imageUrl: m['image_url'],
        category: m['category'] ?? 'web',
        authorName: m['author_name'] ?? 'Anonymous',
        authorId: m['author_id'],
        createdAt: DateTime.tryParse(m['created_at'] ?? '') ?? DateTime.now(),
      );
}

class Category {
  final String id;
  final String name;
  final String emoji;
  const Category(this.id, this.name, this.emoji);
}

const categories = [
  Category('ai', 'AI & ML', '🤖'),
  Category('mobile', 'Mobile', '📱'),
  Category('web', 'Web Dev', '🌐'),
  Category('security', 'Security', '🔒'),
  Category('hardware', 'Hardware', '💻'),
  Category('startups', 'Startups', '🚀'),
  Category('opensource', 'Open Source', '🐧'),
  Category('devops', 'DevOps', '🛠️'),
];

// ============================================================
// 🧠 APP STATE
// ============================================================
class AppState extends ChangeNotifier {
  List<Post> posts = [];
  Set<String> likedIds = {};
  User? user;
  String? username;
  String? role;
  bool loading = true;

  ThemeMode themeMode = ThemeMode.system;
  bool _platformDark = false;

  static const _themeKey = 'theme_mode';

  bool get isWriter => role == 'writer' || role == 'admin';
  bool get isAdmin => role == 'admin';
  bool get isLoggedIn => user != null;

  /// Effective dark state: an explicit Light/Dark choice wins, otherwise
  /// the current platform (system) brightness decides.
  bool get isDark =>
      themeMode == ThemeMode.dark ||
      (themeMode == ThemeMode.system && _platformDark);

  /// Loads the persisted theme choice. Called once during startup.
  Future<void> initTheme() async {
    _platformDark = WidgetsBinding
            .instance.platformDispatcher.platformBrightness ==
        Brightness.dark;
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_themeKey);
    if (saved != null) {
      themeMode = ThemeMode.values.firstWhere(
        (m) => m.name == saved,
        orElse: () => ThemeMode.system,
      );
    }
    AppColors.dark = isDark;
    notifyListeners();
  }

  /// Applies and persists a theme choice.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (themeMode == mode) return;
    themeMode = mode;
    AppColors.dark = isDark;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode.name);
  }

  /// Keeps the effective theme in sync with system brightness changes.
  void setPlatformBrightness(Brightness brightness) {
    final platformDark = brightness == Brightness.dark;
    if (_platformDark == platformDark) return;
    _platformDark = platformDark;
    AppColors.dark = isDark;
    notifyListeners();
  }

  /// Currently open category in the Categories tab (null = grid view).
  String? selectedCategory;

  void selectCategory(String? id) {
    selectedCategory = id;
    notifyListeners();
  }

  Future<void> loadPosts() async {
    loading = true;
    notifyListeners();
    final data = await supabase
        .from('posts')
        .select()
        .order('created_at', ascending: false);
    posts = (data as List).map((e) => Post.fromMap(e)).toList();
    loading = false;
    notifyListeners();
  }

  Future<void> loadLikes() async {
    if (user == null) {
      likedIds = {};
      notifyListeners();
      return;
    }
    final data =
        await supabase.from('likes').select('post_id').eq('user_id', user!.id);
    likedIds = (data as List).map((e) => e['post_id'] as String).toSet();
    notifyListeners();
  }

  Future<void> loadProfile() async {
    if (user == null) {
      username = null;
      role = null;
      notifyListeners();
      return;
    }
    try {
      final data = await supabase
          .from('profiles')
          .select('username, role')
          .eq('id', user!.id)
          .maybeSingle();
      username = (data?['username'] as String?) ??
          (user?.userMetadata?['username'] as String?);
      role = (data?['role'] as String?) ?? 'reader';
    } catch (e) {
      username = user?.userMetadata?['username'] as String?;
      role = 'reader';
    }
    notifyListeners();
  }

  Future<void> toggleLike(String postId) async {
    if (user == null) return;
    if (likedIds.contains(postId)) {
      likedIds.remove(postId);
      notifyListeners();
      await supabase
          .from('likes')
          .delete()
          .eq('user_id', user!.id)
          .eq('post_id', postId);
    } else {
      likedIds.add(postId);
      notifyListeners();
      await supabase
          .from('likes')
          .insert({'user_id': user!.id, 'post_id': postId});
    }
  }

  Future<void> deletePost(String postId) async {
    await supabase.from('posts').delete().eq('id', postId);
    posts.removeWhere((p) => p.id == postId);
    likedIds.remove(postId);
    notifyListeners();
  }

  Future<void> updatePost(
    String postId, {
    required String title,
    required String body,
    required String category,
    String? imageUrl,
  }) async {
    await supabase.from('posts').update({
      'title': title,
      'body': body,
      'category': category,
      'image_url': imageUrl,
    }).eq('id', postId);
    await loadPosts();
  }

  Future<void> deleteAccount() async {
    await supabase.rpc('delete_user');
    await supabase.auth.signOut();
    setUser(null);
  }

  void setUser(User? u) {
    user = u;
    username = u?.userMetadata?['username'] as String?;
    role = null;
    notifyListeners();
    if (u != null) {
      loadProfile();
      loadLikes();
    } else {
      likedIds = {};
      notifyListeners();
    }
  }
}

final appState = AppState();

// ============================================================
// 📰 NEWS TAB — 1 column big cards
// ============================================================
class NewsTab extends StatefulWidget {
  const NewsTab({super.key});
  @override
  State<NewsTab> createState() => _NewsTabState();
}

class _NewsTabState extends State<NewsTab> {
  @override
  void initState() {
    super.initState();
    appState.addListener(_refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (appState.posts.isEmpty) appState.loadPosts();
      appState.setUser(supabase.auth.currentUser);
    });
  }

  @override
  void dispose() {
    appState.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: _topBar(),
      floatingActionButton: appState.isWriter
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.indigo,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const WritePostPage()),
              ),
              icon: const Icon(Icons.edit, color: Colors.white),
              label: const Text('Write',
                  style: TextStyle(color: Colors.white)),
            )
          : null,
      body: appState.loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: appState.loadPosts,
              child: appState.posts.isEmpty
                  ? ListView(
                      children: [
                        const SizedBox(height: 200),
                        Center(
                          child: Text('No posts yet.',
                              style: TextStyle(color: AppColors.slate400)),
                        ),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(14),
                      itemCount: appState.posts.length,
                      itemBuilder: (_, i) =>
                          PostCard(post: appState.posts[i]),
                    ),
            ),
    );
  }
}

// ============================================================
// 📰 POST CARD — big single column
// ============================================================
class PostCard extends StatelessWidget {
  final Post post;
  const PostCard({super.key, required this.post});

  @override
  Widget build(BuildContext context) {
    final liked = appState.likedIds.contains(post.id);

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => PostReaderPage(post: post)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              AspectRatio(
                aspectRatio: 4 / 3,
                child: CachedNetworkImage(
                  imageUrl: post.imageUrl ??
                      'https://picsum.photos/seed/${post.id}/1200/900',
                  fit: BoxFit.cover,
                  memCacheWidth: bannerCacheWidth(context),
                  maxWidthDiskCache: bannerCacheWidth(context),
                  fadeInDuration: const Duration(milliseconds: 150),
                  placeholder: (_, _) =>
                      Container(color: AppColors.slate200),
                  errorWidget: (_, _, _) =>
                      Container(color: AppColors.slate200),
                ),
              ),
              // gradient
              Positioned.fill(
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.black87],
                      stops: [0.45, 1.0],
                    ),
                  ),
                ),
              ),
              // like
              Positioned(
                top: 12,
                right: 12,
                child: GestureDetector(
                  onTap: () async {
                    if (!appState.isLoggedIn) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Sign in to like posts')),
                      );
                      return;
                    }
                    await appState.toggleLike(post.id);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.35),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.favorite,
                      size: 18,
                      color: liked ? Colors.red : Colors.white,
                    ),
                  ),
                ),
              ),
              // bottom content
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      post.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 22,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        AuthorChip(
                          name: post.authorName,
                          authorId: post.authorId,
                          onTap: post.authorId == null
                              ? null
                              : () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => AuthorProfilePage(
                                        authorId: post.authorId!,
                                        authorName: post.authorName,
                                      ),
                                    ),
                                  ),
                        ),
                        const Spacer(),
                        Text(
                          DateFormat('MMM d, y').format(post.createdAt),
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 11),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 👤 AUTHOR CHIP — avatar + name, tappable
// ============================================================
class AuthorChip extends StatelessWidget {
  final String name;
  final String? authorId;
  final VoidCallback? onTap;
  const AuthorChip({
    super.key,
    required this.name,
    this.authorId,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.indigo.withValues(alpha: 0.9),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24, width: 1.5),
            ),
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 📖 POST READER PAGE — full screen
// ============================================================
class PostReaderPage extends StatefulWidget {
  final Post post;
  const PostReaderPage({super.key, required this.post});

  @override
  State<PostReaderPage> createState() => _PostReaderPageState();
}

class _PostReaderPageState extends State<PostReaderPage> {
  @override
  void initState() {
    super.initState();
    appState.addListener(_refresh);
  }

  /// Resolve the live post so edits are reflected here immediately.
  Post get _post => appState.posts.firstWhere(
        (p) => p.id == widget.post.id,
        orElse: () => widget.post,
      );

  @override
  void dispose() {
    appState.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  bool get _isOwner =>
      appState.user?.id != null && appState.user!.id == _post.authorId;

  /// Authors manage their own posts; admins can manage any post.
  bool get _canManage => _isOwner || appState.isAdmin;

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete post?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child:
                const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await appState.deletePost(_post.id);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Delete failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final liked = appState.likedIds.contains(_post.id);
    final cat = categories.firstWhere(
      (c) => c.id == _post.category,
      orElse: () => const Category('web', 'General', '📰'),
    );

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        foregroundColor: AppColors.slate900,
        actions: [
          if (_canManage) ...[
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => WritePostPage(post: _post),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: _delete,
            ),
          ],
        ],
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          // hero image
          CachedNetworkImage(
            imageUrl: _post.imageUrl ??
                'https://picsum.photos/seed/${_post.id}/1200/900',
            height: 260,
            width: double.infinity,
            fit: BoxFit.cover,
            memCacheWidth: bannerCacheWidth(context),
            maxWidthDiskCache: bannerCacheWidth(context),
            fadeInDuration: const Duration(milliseconds: 150),
            placeholder: (_, _) => Container(
                height: 260, color: AppColors.slate200),
            errorWidget: (_, _, _) => Container(
                height: 260, color: AppColors.slate200),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // category pill
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.indigo.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${cat.emoji}  ${cat.name}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.indigo,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                // title
                Text(
                  _post.title,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                    color: AppColors.slate900,
                  ),
                ),
                const SizedBox(height: 16),
                // author row
                Row(
                  children: [
                    GestureDetector(
                      onTap: _post.authorId == null
                          ? null
                          : () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => AuthorProfilePage(
                                    authorId: _post.authorId!,
                                    authorName: _post.authorName,
                                  ),
                                ),
                              ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: AppColors.indigo,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              _post.authorName.isNotEmpty
                                  ? _post.authorName[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _post.authorName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                DateFormat('MMM d, y')
                                    .format(_post.createdAt),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.slate400,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: Icon(
                        Icons.favorite,
                        color: liked ? Colors.red : AppColors.slate400,
                      ),
                      onPressed: () async {
                        if (!appState.isLoggedIn) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Sign in to like posts')),
                          );
                          return;
                        }
                        await appState.toggleLike(_post.id);
                      },
                    ),
                  ],
                ),
                const Divider(height: 32),
                // body
                Text(
                  _post.body,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.6,
                    color: AppColors.slate900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ✍️ WRITE POST PAGE — full screen
// ============================================================
class WritePostPage extends StatefulWidget {
  /// The post to edit, or null to create a new one.
  final Post? post;
  const WritePostPage({super.key, this.post});
  @override
  State<WritePostPage> createState() => _WritePostPageState();
}

class _WritePostPageState extends State<WritePostPage> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _imageUrl = TextEditingController();
  String _category = 'web';
  bool _saving = false;

  bool get _isEditing => widget.post != null;

  @override
  void initState() {
    super.initState();
    final post = widget.post;
    if (post != null) {
      _title.text = post.title;
      _body.text = post.body;
      _imageUrl.text = post.imageUrl ?? '';
      _category = post.category;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _imageUrl.dispose();
    super.dispose();
  }

  Future<void> _publish() async {
    if (_title.text.trim().isEmpty || _body.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Title and body required')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final imageUrl =
          _imageUrl.text.trim().isEmpty ? null : _imageUrl.text.trim();
      if (_isEditing) {
        await appState.updatePost(
          widget.post!.id,
          title: _title.text.trim(),
          body: _body.text.trim(),
          category: _category,
          imageUrl: imageUrl,
        );
      } else {
        await supabase.from('posts').insert({
          'title': _title.text.trim(),
          'body': _body.text.trim(),
          'category': _category,
          'image_url': imageUrl,
          'author_id': appState.user!.id,
          'author_name': appState.username ?? 'Anonymous',
        });
        await appState.loadPosts();
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        foregroundColor: AppColors.slate900,
        title: Text(_isEditing ? 'Edit Post' : 'New Post',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          TextButton(
            onPressed: _saving ? null : _publish,
            child: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_isEditing ? 'Save' : 'Publish',
                    style: const TextStyle(
                        color: AppColors.indigo,
                        fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _title,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
            decoration: const InputDecoration(
              hintText: 'Title',
              border: InputBorder.none,
            ),
          ),
          const Divider(),
          const SizedBox(height: 8),
          TextField(
            controller: _body,
            maxLines: null,
            minLines: 10,
            style: const TextStyle(fontSize: 16, height: 1.5),
            decoration: const InputDecoration(
              hintText: 'Write your story...',
              border: InputBorder.none,
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _imageUrl,
            decoration: const InputDecoration(
              labelText: 'Cover image URL (optional)',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.image_outlined),
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(
              labelText: 'Category',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.category_outlined),
            ),
            items: categories
                .map((c) => DropdownMenuItem(
                      value: c.id,
                      child: Text('${c.emoji}  ${c.name}'),
                    ))
                .toList(),
            onChanged: (v) => setState(() => _category = v!),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 👤 AUTHOR PROFILE PAGE
// ============================================================
class AuthorProfilePage extends StatefulWidget {
  final String authorId;
  final String authorName;
  const AuthorProfilePage({
    super.key,
    required this.authorId,
    required this.authorName,
  });

  @override
  State<AuthorProfilePage> createState() => _AuthorProfilePageState();
}

class _AuthorProfilePageState extends State<AuthorProfilePage> {
  List<Post> _authorPosts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await supabase
          .from('posts')
          .select()
          .eq('author_id', widget.authorId)
          .order('created_at', ascending: false);
      _authorPosts =
          (data as List).map((e) => Post.fromMap(e)).toList();
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        foregroundColor: AppColors.slate900,
        title: const Text('Author'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // header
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
                  child: Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.indigo,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          widget.authorName.isNotEmpty
                              ? widget.authorName[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.authorName,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_authorPosts.length} post${_authorPosts.length == 1 ? "" : "s"}',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.slate400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text('Posts',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                if (_authorPosts.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 30),
                    child: Center(
                      child: Text('No posts yet.',
                          style: TextStyle(color: AppColors.slate400)),
                    ),
                  )
                else
                  ..._authorPosts.map((p) => PostCard(post: p)),
              ],
            ),
    );
  }
}

// ============================================================
// 🗂 CATEGORIES TAB
// ============================================================
class CategoriesTab extends StatefulWidget {
  const CategoriesTab({super.key});
  @override
  State<CategoriesTab> createState() => _CategoriesTabState();
}

class _CategoriesTabState extends State<CategoriesTab> {
  @override
  void initState() {
    super.initState();
    appState.addListener(_refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (appState.posts.isEmpty) appState.loadPosts();
    });
  }

  @override
  void dispose() {
    appState.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final selected = appState.selectedCategory;
    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: _topBar(
        title: selected == null
            ? 'Categories'
            : categories.firstWhere((c) => c.id == selected).name,
        leading: selected != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => appState.selectCategory(null),
              )
            : null,
      ),
      body: selected == null ? _categoriesGrid() : _categoryPosts(),
    );
  }

  Widget _categoriesGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.4,
      ),
      itemCount: categories.length,
      itemBuilder: (_, i) {
        final c = categories[i];
        final count =
            appState.posts.where((p) => p.category == c.id).length;
        return GestureDetector(
          onTap: () => appState.selectCategory(c.id),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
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
                Text(c.emoji, style: const TextStyle(fontSize: 28)),
                const Spacer(),
                Text(c.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14)),
                Text('$count posts',
                    style: TextStyle(
                        fontSize: 11, color: AppColors.slate400)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _categoryPosts() {
    final filtered = appState.posts
        .where((p) => p.category == appState.selectedCategory)
        .toList();
    if (filtered.isEmpty) {
      return Center(
        child: Text('No posts in this category yet.',
            style: TextStyle(color: AppColors.slate400)),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: filtered.length,
      itemBuilder: (_, i) => PostCard(post: filtered[i]),
    );
  }
}

// ============================================================
// 👤 PROFILE TAB
// ============================================================
class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});
  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _msg;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    appState.addListener(_refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      appState.setUser(supabase.auth.currentUser);
    });
  }

  @override
  void dispose() {
    appState.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  Future<void> _signIn() async {
    try {
      final res = await supabase.auth.signInWithPassword(
        email: _email.text.trim(),
        password: _password.text.trim(),
      );
      appState.setUser(res.user);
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
      final res = await supabase.auth.signUp(
        email: _email.text.trim(),
        password: _password.text.trim(),
        data: {'username': _username.text.trim()},
      );
      appState.setUser(res.user);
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
    await supabase.auth.signOut();
    appState.setUser(null);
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
            'This will permanently delete your account, posts, and likes.'),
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
      await appState.deleteAccount();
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
      appBar: _topBar(title: 'Profile'),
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
                    selected: {appState.themeMode},
                    showSelectedIcon: false,
                    onSelectionChanged: (selection) =>
                        appState.setThemeMode(selection.first),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: appState.user == null ? _signedOut() : _signedIn(),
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
    // ✅ FIX: liked posts come from posts list, filtered by likedIds
    final liked = appState.posts
        .where((p) => appState.likedIds.contains(p.id))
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
                  (appState.username ?? 'U')[0].toUpperCase(),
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
                      appState.username ?? 'user',
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 15),
                    ),
                    Text(
                      appState.user?.email ?? '',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12, color: AppColors.slate400),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: appState.isWriter
                            ? AppColors.indigo.withValues(alpha: 0.12)
                            : AppColors.slate200,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        appState.role ?? 'reader',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: appState.isWriter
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
        Text('❤️ Liked Posts (${liked.length})',
            style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        if (liked.isEmpty)
          Text('No liked posts yet.',
              style: TextStyle(fontSize: 13, color: AppColors.slate400))
        else
          ...liked.map((p) => PostCard(post: p)),

        const SizedBox(height: 24),
        const Text('✍️ Favourite Authors',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        Text('No favourite authors yet.',
            style: TextStyle(fontSize: 13, color: AppColors.slate400)),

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

// ============================================================
// 🔝 SHARED TOP BAR
// ============================================================
PreferredSizeWidget _topBar({String? title, Widget? leading}) {
  return AppBar(
    elevation: 0,
    scrolledUnderElevation: 0.5,
    backgroundColor: AppColors.surface.withValues(alpha: 0.95),
    foregroundColor: AppColors.slate900,
    leading: leading,
    titleSpacing: leading == null ? 16 : 0,
    title: title == null
        ? RichText(
            text: TextSpan(
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.slate900),
              children: const [
                TextSpan(text: 'Tech'),
                TextSpan(
                    text: 'Blog', style: TextStyle(color: AppColors.indigo)),
              ],
            ),
          )
        : Text(title,
            style: const TextStyle(
                fontSize: 18, fontWeight: FontWeight.bold)),
    actions: [
      IconButton(
        icon: const Icon(Icons.search),
        onPressed: () {},
      ),
    ],
  );
}