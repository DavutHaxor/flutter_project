import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../state/app_state.dart';
import '../../categories/models/category.dart';
import '../models/post.dart';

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
