import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../state/app_state.dart';
import '../state/reactions_controller.dart';

// ============================================================
// 😀 REACTION BAR — tappable emoji chips under a comment
// ============================================================
/// Shows the emojis people used on a comment with their counts (yours are
/// highlighted; tap to toggle) plus an "add reaction" button with the
/// full emoji set.
class ReactionBar extends StatelessWidget {
  final ReactionsController controller;
  final String commentId;

  const ReactionBar({
    super.key,
    required this.controller,
    required this.commentId,
  });

  Future<void> _toggle(BuildContext context, String emoji) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!appState.auth.isLoggedIn) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Sign in to react')),
      );
      return;
    }
    try {
      await controller.toggle(commentId, emoji);
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not save your reaction.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final counts = controller.countsFor(commentId);
        return Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final e in counts.entries)
              _Chip(
                emoji: e.key,
                count: e.value,
                mine: controller.reacted(commentId, e.key),
                onTap: () => _toggle(context, e.key),
              ),
            _AddReactionButton(
              onPicked: (emoji) => _toggle(context, emoji),
              isMine: (emoji) => controller.reacted(commentId, emoji),
            ),
          ],
        );
      },
    );
  }
}

class _Chip extends StatelessWidget {
  final String emoji;
  final int count;
  final bool mine;
  final VoidCallback onTap;

  const _Chip({
    required this.emoji,
    required this.count,
    required this.mine,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: mine,
      label: '$emoji $count${mine ? ', you reacted' : ''}',
      child: Material(
        color: mine
            ? AppColors.indigo.withValues(alpha: 0.14)
            : AppColors.slate100,
        shape: StadiumBorder(
          side: BorderSide(
            color: mine ? AppColors.indigo : Colors.transparent,
            width: 1.2,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(emoji, style: const TextStyle(fontSize: 14)),
                const SizedBox(width: 5),
                Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: mine ? AppColors.indigo : AppColors.slate600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddReactionButton extends StatelessWidget {
  final ValueChanged<String> onPicked;
  final bool Function(String emoji) isMine;

  const _AddReactionButton({required this.onPicked, required this.isMine});

  Future<void> _open(BuildContext context) async {
    final box = context.findRenderObject() as RenderBox;
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;
    final topLeft = box.localToGlobal(Offset.zero, ancestor: overlay);

    final picked = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        topLeft.dx,
        topLeft.dy - 56,
        overlay.size.width - topLeft.dx,
        0,
      ),
      color: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
      items: [
        PopupMenuItem<String>(
          enabled: false,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final e in ReactionsController.emojis)
                Builder(
                  builder: (itemContext) => InkResponse(
                    radius: 22,
                    onTap: () => Navigator.of(itemContext).pop(e),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: isMine(e)
                          ? BoxDecoration(
                              color: AppColors.indigo.withValues(alpha: 0.14),
                              shape: BoxShape.circle,
                            )
                          : null,
                      child: Text(e, style: const TextStyle(fontSize: 24)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
    if (picked != null) onPicked(picked);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Add reaction',
      child: Material(
        color: AppColors.slate100,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => _open(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Icon(
              Icons.add_reaction_outlined,
              size: 16,
              color: AppColors.slate400,
            ),
          ),
        ),
      ),
    );
  }
}
