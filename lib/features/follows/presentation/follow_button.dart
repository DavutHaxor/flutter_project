import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../state/app_state.dart';

// ============================================================
// 🔔 FOLLOW BUTTON — YouTube-style "Follow" / "Following"
// ============================================================
/// Hidden for posts without an author and for the user's own posts.
/// Unfollowing asks for confirmation first.
class FollowButton extends StatelessWidget {
  final String? authorId;
  final String authorName;
  final bool compact;
  const FollowButton({
    super.key,
    required this.authorId,
    required this.authorName,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([appState.follows, appState.auth]),
      builder: (context, _) {
        final id = authorId;
        if (id == null || id == appState.auth.user?.id) {
          return const SizedBox.shrink();
        }
        final following = appState.follows.isFollowing(id);
        final style = ButtonStyle(
          visualDensity: compact ? VisualDensity.compact : null,
          padding: WidgetStatePropertyAll(EdgeInsets.symmetric(
              horizontal: compact ? 12 : 18, vertical: 0)),
          shape: const WidgetStatePropertyAll(StadiumBorder()),
        );
        final label = Text(following ? 'Following' : 'Follow',
            style: TextStyle(
                fontSize: compact ? 12 : 14, fontWeight: FontWeight.w600));
        return following
            ? OutlinedButton.icon(
                style: style.copyWith(
                  foregroundColor: WidgetStatePropertyAll(AppColors.slate600),
                ),
                onPressed: () => unfollowWithConfirm(context, id, authorName),
                icon: Icon(Icons.notifications_active_outlined,
                    size: compact ? 16 : 18),
                label: label,
              )
            : FilledButton(
                style: style.copyWith(
                  backgroundColor:
                      const WidgetStatePropertyAll(AppColors.indigo),
                ),
                onPressed: () => _follow(context, id),
                child: label,
              );
      },
    );
  }

  Future<void> _follow(BuildContext context, String id) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!appState.auth.isLoggedIn) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Sign in to follow authors')));
      return;
    }
    try {
      await appState.follows.toggle(authorId: id, authorName: authorName);
    } catch (_) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Something went wrong. Try again.')));
    }
  }
}

/// Asks "Unfollow X?" and unfollows on yes.
Future<void> unfollowWithConfirm(
    BuildContext context, String authorId, String authorName) async {
  final messenger = ScaffoldMessenger.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Unfollow $authorName?'),
      content: const Text(
          'Their posts will no longer appear in your Following feed.'),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel')),
        TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Unfollow')),
      ],
    ),
  );
  if (ok != true || !appState.follows.isFollowing(authorId)) return;
  try {
    await appState.follows.toggle(authorId: authorId, authorName: authorName);
  } catch (_) {
    messenger.showSnackBar(
        const SnackBar(content: Text('Something went wrong. Try again.')));
  }
}
