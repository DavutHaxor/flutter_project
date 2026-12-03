import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../state/app_state.dart';
import '../state/comments_controller.dart';

// ============================================================
// 💬 COMMENT COMPOSER
// ============================================================
/// Bottom composer pinned above the keyboard. Shows a sign-in prompt when the
/// user is signed out.
class CommentComposer extends StatefulWidget {
  final CommentsController controller;

  const CommentComposer({super.key, required this.controller});

  @override
  State<CommentComposer> createState() => _CommentComposerState();
}

class _CommentComposerState extends State<CommentComposer> {
  final _text = TextEditingController();

  bool get _canSend => _text.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _text.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _text.removeListener(_onTextChanged);
    _text.dispose();
    super.dispose();
  }

  void _onTextChanged() => setState(() {});

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty) return;

    final user = appState.auth.user;
    if (user == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Sign in to comment.')));
      return;
    }

    final username = appState.auth.username?.trim();
    try {
      await widget.controller.add(
        body: body,
        authorId: user.id,
        authorName: (username == null || username.isEmpty)
            ? 'Anonymous'
            : username,
      );
      if (!mounted) return;
      _text.clear();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not post comment.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!appState.auth.isLoggedIn) return _signedOut();

    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final sending = widget.controller.sending;

        return SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.slate200)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _text,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 5000,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.newline,
                    decoration: InputDecoration(
                      hintText: 'Add a comment...',
                      counterText: '',
                      isDense: true,
                      filled: true,
                      fillColor: AppColors.slate50,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide(color: AppColors.slate200),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide(color: AppColors.slate200),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: const BorderSide(color: AppColors.indigo),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 42,
                  height: 42,
                  child: FilledButton(
                    onPressed: sending || !_canSend ? null : _send,
                    style: FilledButton.styleFrom(
                      padding: EdgeInsets.zero,
                      backgroundColor: AppColors.indigo,
                      disabledBackgroundColor: sending
                          ? AppColors.indigo
                          : AppColors.slate200,
                      shape: const CircleBorder(),
                    ),
                    child: sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            Icons.send,
                            size: 19,
                            color: _canSend ? Colors.white : AppColors.slate400,
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _signedOut() {
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.slate200)),
        ),
        child: Row(
          children: [
            Icon(Icons.lock_outline, size: 18, color: AppColors.slate400),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Sign in from the Profile tab to comment.',
                style: TextStyle(fontSize: 13, color: AppColors.slate400),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
