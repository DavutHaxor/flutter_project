import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../state/app_state.dart';

// ============================================================
// 🔼🔖 POST ACTIONS — vote control and save button
// ============================================================
const _upColor = Color(0xFFFF5722); // Reddit-like orange
const _downColor = Color(0xFF6C5CE7); // brand violet

/// Runs [action] for a signed-in user, otherwise asks them to sign in.
/// Reports failures (e.g. missing tables / offline) with a snackbar.
Future<void> _guarded(
  BuildContext context,
  String signInMessage,
  Future<void> Function() action,
) async {
  final messenger = ScaffoldMessenger.of(context);
  if (!appState.auth.isLoggedIn) {
    messenger.showSnackBar(SnackBar(content: Text(signInMessage)));
    return;
  }
  try {
    await action();
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Something went wrong. Try again.')),
    );
  }
}

/// Compact score display: 1234 -> 1.2k.
String formatScore(int n) {
  final a = n.abs();
  if (a < 1000) return '$n';
  final s = (a / 1000).toStringAsFixed(a < 10000 ? 1 : 0);
  return '${n < 0 ? '-' : ''}${s.replaceAll('.0', '')}k';
}

/// ▲ score ▼ — horizontal pill, or a vertical column for list rows.
class VoteControl extends StatelessWidget {
  final String postId;
  final bool vertical;
  final bool onImage;

  const VoteControl(
    this.postId, {
    super.key,
    this.vertical = false,
    this.onImage = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState.votes,
      builder: (context, _) {
        final votes = appState.votes;
        final mine = votes.myVoteOn(postId);
        final score = votes.scoreOf(postId);
        final neutral = onImage ? const Color(0xFF16151A) : AppColors.slate600;
        final scoreColor = mine > 0
            ? _upColor
            : mine < 0
                ? _downColor
                : neutral;

        Widget arrow(int dir) {
          final active = mine == dir;
          return Semantics(
            button: true,
            label: dir > 0 ? 'Upvote' : 'Downvote',
            selected: active,
            child: InkResponse(
              radius: 18,
              onTap: () => _guarded(
                context,
                'Sign in to vote',
                () => dir > 0
                    ? votes.upvote(postId)
                    : votes.downvote(postId),
              ),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  dir > 0
                      ? (active
                          ? Icons.arrow_upward_rounded
                          : Icons.arrow_upward_outlined)
                      : (active
                          ? Icons.arrow_downward_rounded
                          : Icons.arrow_downward_outlined),
                  size: 18,
                  color: active ? (dir > 0 ? _upColor : _downColor) : neutral,
                ),
              ),
            ),
          );
        }

        final label = Text(
          formatScore(score),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: scoreColor,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        );

        final children = [arrow(1), label, arrow(-1)];
        return Container(
          padding: vertical
              ? const EdgeInsets.symmetric(vertical: 2)
              : const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: onImage
                ? Colors.white.withValues(alpha: 0.9)
                : AppColors.slate100,
            borderRadius: BorderRadius.circular(99),
          ),
          child: vertical
              ? Column(mainAxisSize: MainAxisSize.min, children: children)
              : Row(mainAxisSize: MainAxisSize.min, children: children),
        );
      },
    );
  }
}

/// X-style bookmark toggle.
class SaveButton extends StatelessWidget {
  final String postId;
  final bool onImage;
  final double size;

  const SaveButton(
    this.postId, {
    super.key,
    this.onImage = false,
    this.size = 18,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState.bookmarks,
      builder: (context, _) {
        final saved = appState.bookmarks.isSaved(postId);
        final icon = Icon(
          saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
          size: size,
          color: saved
              ? AppColors.indigo
              : (onImage ? const Color(0xFF16151A) : AppColors.slate600),
        );
        return Semantics(
          button: true,
          label: saved ? 'Remove from saved' : 'Save post',
          child: InkResponse(
            radius: size + 6,
            onTap: () => _guarded(
              context,
              'Sign in to save posts',
              () async {
                await appState.bookmarks.toggle(postId);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(
                    duration: const Duration(milliseconds: 1200),
                    content: Text(
                      appState.bookmarks.isSaved(postId)
                          ? 'Saved to your bookmarks'
                          : 'Removed from bookmarks',
                    ),
                  ));
              },
            ),
            child: onImage
                ? Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      shape: BoxShape.circle,
                    ),
                    child: icon,
                  )
                : Padding(padding: const EdgeInsets.all(4), child: icon),
          ),
        );
      },
    );
  }
}
