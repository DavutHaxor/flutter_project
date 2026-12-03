import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/image_cache.dart';
import '../../../../core/widgets/author_chip.dart';
import '../../../../state/app_state.dart';
import '../../../categories/models/category.dart';
import '../../models/post.dart';
import '../author_profile_page.dart';
import '../post_reader_page.dart';

String _imageFor(Post p) =>
    p.imageUrl ?? 'https://picsum.photos/seed/${p.id}/1200/900';

String _categoryName(String id) => categories
    .firstWhere((c) => c.id == id, orElse: () => Category(id, id, ''))
    .name;

void _openPost(BuildContext context, Post post) => Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PostReaderPage(post: post)),
    );

void _openAuthor(BuildContext context, Post post) {
  if (post.authorId == null) return;
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => AuthorProfilePage(
        authorId: post.authorId!,
        authorName: post.authorName,
      ),
    ),
  );
}

/// Small rounded category tag.
class CategoryTag extends StatelessWidget {
  final String category;
  final bool onImage;
  const CategoryTag(this.category, {super.key, this.onImage = false});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.category(category);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: onImage ? Colors.white.withValues(alpha: 0.22) : c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        _categoryName(category).toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          letterSpacing: 0.8,
          fontWeight: FontWeight.w800,
          color: onImage ? Colors.white : c,
        ),
      ),
    );
  }
}

class _LikeButton extends StatelessWidget {
  final Post post;
  final bool onImage;
  const _LikeButton(this.post, {this.onImage = false});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState.likes,
      builder: (context, _) => _build(context),
    );
  }

  Widget _build(BuildContext context) {
    final liked = appState.likes.likedIds.contains(post.id);
    return GestureDetector(
      onTap: () async {
        if (!appState.auth.isLoggedIn) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Sign in to like posts')),
          );
          return;
        }
        await appState.likes.toggle(post.id);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: onImage
              ? Colors.white.withValues(alpha: 0.9)
              : (liked ? const Color(0x1FFF4D6D) : AppColors.slate100),
          shape: BoxShape.circle,
        ),
        child: Icon(
          liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          size: 18,
          color: liked ? const Color(0xFFFF4D6D) : const Color(0xFF16151A),
        ),
      ),
    );
  }
}

// ============================================================
// 📰 POST CARD — featured hero card (image with overlay)
// ============================================================
class PostCard extends StatelessWidget {
  final Post post;
  const PostCard({super.key, required this.post});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _openPost(context, post),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            children: [
              AspectRatio(
                aspectRatio: 4 / 4.2,
                child: CachedNetworkImage(
                    imageUrl: _imageFor(post),
                    fit: BoxFit.cover,
                    memCacheWidth: bannerCacheWidth(context),
                    maxWidthDiskCache: bannerCacheWidth(context),
                    fadeInDuration: const Duration(milliseconds: 150),
                    placeholder: (_, _) => Container(color: AppColors.slate200),
                    errorWidget: (_, _, _) =>
                        Container(color: AppColors.slate200),
                  ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.05),
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.85),
                      ],
                      stops: const [0, 0.4, 1],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 16,
                left: 16,
                right: 16,
                child: Row(
                  children: [
                    CategoryTag(post.category, onImage: true),
                    const Spacer(),
                    _LikeButton(post, onImage: true),
                  ],
                ),
              ),
              Positioned(
                left: 20,
                right: 20,
                bottom: 20,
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
                        fontSize: 24,
                        height: 1.15,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        AuthorChip(
                          name: post.authorName,
                          authorId: post.authorId,
                          onTap: post.authorId == null
                              ? null
                              : () => _openAuthor(context, post),
                        ),
                        const Spacer(),
                        Text(
                          DateFormat('MMM d').format(post.createdAt),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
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
// 🧾 POST LIST TILE — compact row card (thumbnail + text)
// ============================================================
class PostListTile extends StatelessWidget {
  final Post post;
  const PostListTile({super.key, required this.post});

  @override
  Widget build(BuildContext context) {
    final minutes = (post.body.split(RegExp(r'\s+')).length / 200).ceil();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => _openPost(context, post),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    width: 96,
                    height: 96,
                    child: CachedNetworkImage(
                        imageUrl: _imageFor(post),
                        fit: BoxFit.cover,
                        memCacheWidth: 300,
                        placeholder: (_, _) =>
                            Container(color: AppColors.slate200),
                        errorWidget: (_, _, _) =>
                            Container(color: AppColors.slate200),
                      ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: SizedBox(
                    height: 96,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CategoryTag(post.category),
                        const SizedBox(height: 6),
                        Text(
                          post.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.25,
                            fontWeight: FontWeight.w700,
                            color: AppColors.slate900,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${post.authorName} · '
                          '${DateFormat('MMM d').format(post.createdAt)} · '
                          '$minutes min',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 11.5, color: AppColors.slate400),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                _LikeButton(post),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
