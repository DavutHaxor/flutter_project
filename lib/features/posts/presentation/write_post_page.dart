import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../state/app_state.dart';
import '../../categories/models/category.dart';
import '../domain/markdown_editing.dart';
import '../models/post.dart';
import 'widgets/markdown_content.dart';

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
  final _bodyFocus = FocusNode();
  final _imageUrl = TextEditingController();
  String _category = 'web';
  bool _saving = false;
  bool _preview = false;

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
    _bodyFocus.dispose();
    _imageUrl.dispose();
    super.dispose();
  }

  /// Applies a Markdown transform to the body and keeps the keyboard up.
  void _apply(TextEditingValue Function(TextEditingValue value) transform) {
    _body.value = transform(_body.value);
    _bodyFocus.requestFocus();
    setState(() {});
  }

  Future<void> _publish() async {
    if (_title.text.trim().isEmpty || _body.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Title and body required')));
      return;
    }
    setState(() => _saving = true);
    try {
      final imageUrl = _imageUrl.text.trim().isEmpty
          ? null
          : _imageUrl.text.trim();
      if (_isEditing) {
        await appState.updatePost(
          widget.post!.id,
          title: _title.text.trim(),
          body: _body.text.trim(),
          category: _category,
          imageUrl: imageUrl,
        );
      } else {
        await appState.createPost(
          title: _title.text.trim(),
          body: _body.text.trim(),
          category: _category,
          imageUrl: imageUrl,
        );
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _formatToolbar() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.slate50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.slate200),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(
          children: [
            _headingButton('H1', 1),
            _headingButton('H2', 2),
            _headingButton('H3', 3),
            _toolbarDivider(),
            _formatButton(
              Icons.format_bold,
              'Bold',
              () => _apply((value) => wrapSelection(value, '**')),
            ),
            _formatButton(
              Icons.format_italic,
              'Italic',
              () => _apply((value) => wrapSelection(value, '*')),
            ),
            _toolbarDivider(),
            _formatButton(
              Icons.format_list_bulleted,
              'Bullet list',
              () => _apply(toggleBulletList),
            ),
            _formatButton(
              Icons.format_list_numbered,
              'Numbered list',
              () => _apply(toggleNumberedList),
            ),
            _formatButton(
              Icons.format_quote,
              'Quote',
              () => _apply(toggleBlockquote),
            ),
            _formatButton(
              Icons.code,
              'Code block',
              () => _apply(insertCodeBlock),
            ),
            _formatButton(Icons.link, 'Link', () => _apply(insertLink)),
            _formatButton(
              Icons.smart_display_outlined,
              'YouTube video',
              () => _apply(insertYouTube),
            ),
          ],
        ),
      ),
    );
  }

  Widget _headingButton(String label, int level) {
    return TextButton(
      style: TextButton.styleFrom(
        minimumSize: const Size(36, 36),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        foregroundColor: AppColors.slate600,
      ),
      onPressed: () => _apply((value) => toggleHeading(value, level)),
      child: Text(
        label,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
      ),
    );
  }

  Widget _formatButton(IconData icon, String tooltip, VoidCallback onPressed) {
    return IconButton(
      tooltip: tooltip,
      iconSize: 19,
      visualDensity: VisualDensity.compact,
      onPressed: onPressed,
      icon: Icon(icon, color: AppColors.slate600),
    );
  }

  Widget _toolbarDivider() {
    return Container(
      width: 1,
      height: 22,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      color: AppColors.slate200,
    );
  }

  Widget _previewBody() {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 260),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.slate50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.slate200),
      ),
      child: _body.text.trim().isEmpty
          ? Text(
              'Nothing to preview yet.',
              style: TextStyle(color: AppColors.slate400),
            )
          : MarkdownContent(data: _body.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        foregroundColor: AppColors.slate900,
        title: Text(
          _isEditing ? 'Edit Post' : 'New Post',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: _preview ? 'Edit' : 'Preview',
            icon: Icon(
              _preview ? Icons.edit_outlined : Icons.visibility_outlined,
            ),
            onPressed: () => setState(() => _preview = !_preview),
          ),
          TextButton(
            onPressed: _saving ? null : _publish,
            child: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    _isEditing ? 'Save' : 'Publish',
                    style: const TextStyle(
                      color: AppColors.indigo,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _title,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            decoration: const InputDecoration(
              hintText: 'Title',
              border: InputBorder.none,
            ),
          ),
          const Divider(),
          const SizedBox(height: 8),
          if (_preview)
            _previewBody()
          else ...[
            _formatToolbar(),
            const SizedBox(height: 8),
            TextField(
              controller: _body,
              focusNode: _bodyFocus,
              maxLines: null,
              minLines: 12,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              style: const TextStyle(fontSize: 16, height: 1.5),
              decoration: const InputDecoration(
                hintText: 'Write your story...',
                border: InputBorder.none,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Markdown: **bold**, *italic*, # Heading, ## Subheading, - list, `code`',
              style: TextStyle(fontSize: 11, color: AppColors.slate400),
            ),
          ],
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
                .map(
                  (c) => DropdownMenuItem(
                    value: c.id,
                    child: Text('${c.emoji}  ${c.name}'),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _category = v!),
          ),
        ],
      ),
    );
  }
}
