import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/image_cache.dart';
import '../../../../core/widgets/author_chip.dart';
import '../../../../state/app_state.dart';
import '../../models/post.dart';
import '../author_profile_page.dart';
import '../post_reader_page.dart';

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
