import 'package:flutter/material.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import '../services/post_service.dart';

class CreatePostPage extends StatefulWidget {
  const CreatePostPage({super.key});

  @override
  State<CreatePostPage> createState() =>
      _CreatePostPageState();
}

class _CreatePostPageState extends State<CreatePostPage> {

  final ImagePicker _imagePicker = ImagePicker();

  final List<XFile> _selectedImages = [];

  final PostService _postService = PostService();

  final TextEditingController _contentController =
      TextEditingController();

  bool _isSubmitting = false;

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
  final images = await _imagePicker.pickMultiImage(
    imageQuality: 85,
  );

  if (images.isEmpty || !mounted) {
    return;
  }

  final remainingCount = 9 - _selectedImages.length;

  setState(() {
    _selectedImages.addAll(
      images.take(remainingCount),
    );
  });

  if (images.length > remainingCount && mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('每篇帖子最多上传 9 张照片'),
      ),
    );
  }
}

void _removeImage(int index) {
  setState(() {
    _selectedImages.removeAt(index);
  });
}

  Future<void> _publishPost() async {
    if (_isSubmitting) return;

    final content = _contentController.text.trim();

    if (content.isEmpty && _selectedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('请输入内容或选择照片'),
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      await _postService.createPost(
        content: content,
        imageFiles: _selectedImages
          .map((image) => File(image.path))
          .toList(),
      );

      if (!mounted) return;

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('发布失败：$e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(
      title: const Text('发布帖子'),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : _publishPost,
          child: _isSubmitting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
              : const Text('发布'),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: _contentController,
          autofocus: true,
          maxLines: null,
          minLines: 8,
          maxLength: 1000,
          textInputAction: TextInputAction.newline,
          decoration: const InputDecoration(
            hintText: '分享一些内容吧……',
            alignLabelWithHint: true,
            border: OutlineInputBorder(),
          ),
        ),

        const SizedBox(height: 16),

        OutlinedButton.icon(
          onPressed: _isSubmitting ? null : _pickImages,
          icon: const Icon(
            Icons.photo_library_outlined,
          ),
          label: Text(
            _selectedImages.isEmpty
                ? '选择照片'
                : '已选择 ${_selectedImages.length}/9 张',
          ),
        ),

        if (_selectedImages.isNotEmpty) ...[
          const SizedBox(height: 16),

          SizedBox(
            height: 120,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _selectedImages.length,
              separatorBuilder: (context, index) {
                return const SizedBox(width: 8);
              },
              itemBuilder: (context, index) {
                return Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        File(
                          _selectedImages[index].path,
                        ),
                        width: 120,
                        height: 120,
                        fit: BoxFit.cover,
                      ),
                    ),

                    Positioned(
                      top: 4,
                      right: 4,
                      child: IconButton.filled(
                        onPressed: _isSubmitting
                            ? null
                            : () {
                                _removeImage(index);
                              },
                        icon: const Icon(
                          Icons.close,
                          size: 18,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ],
    ),
  );
}
}