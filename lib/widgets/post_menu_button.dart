import 'package:flutter/material.dart';

import '../models/post.dart';

enum PostMenuAction {
  togglePrivacy,
  delete,
}

class PostMenuButton extends StatelessWidget {
  const PostMenuButton({
    super.key,
    required this.post,
    required this.onTogglePrivacy,
    required this.onDelete,
  });

  final Post post;
  final VoidCallback onTogglePrivacy;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<PostMenuAction>(
      tooltip: '帖子设置',
      onSelected: (action) {
        switch (action) {
          case PostMenuAction.togglePrivacy:
            onTogglePrivacy();
            break;

          case PostMenuAction.delete:
            onDelete();
            break;
        }
      },
      itemBuilder: (context) {
        return [
          PopupMenuItem(
            value: PostMenuAction.togglePrivacy,
            child: Row(
              children: [
                Icon(
                  post.isPrivate
                      ? Icons.public
                      : Icons.lock_outline,
                ),
                const SizedBox(width: 12),
                Text(
                  post.isPrivate
                      ? '设为公开'
                      : '设为私享',
                ),
              ],
            ),
          ),
          const PopupMenuDivider(),
          const PopupMenuItem(
            value: PostMenuAction.delete,
            child: Row(
              children: [
                Icon(
                  Icons.delete_outline,
                  color: Colors.red,
                ),
                SizedBox(width: 12),
                Text(
                  '删除帖子',
                  style: TextStyle(
                    color: Colors.red,
                  ),
                ),
              ],
            ),
          ),
        ];
      },
    );
  }
}