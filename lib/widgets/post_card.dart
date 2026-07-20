import 'package:flutter/material.dart';

import '../models/post.dart';
import '../services/post_service.dart';

class PostCard extends StatelessWidget {
  const PostCard({
    super.key,
    required this.post,
    required this.onOpenDetail,
    required this.onToggleLike,
    required this.menu,
  });

  final Post post;
  final VoidCallback onOpenDetail;
  final VoidCallback onToggleLike;
  final Widget menu;

  @override
  Widget build(BuildContext context) {
    final postService = PostService();

    final authorName = post.authorName.trim();
    final firstCharacter =
        authorName.isEmpty ? '?' : authorName[0].toUpperCase();

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  child: Text(firstCharacter),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.authorName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _formatDate(post.createdAt),
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall,
                      ),
                      if (post.isPrivate)
                        const Padding(
                          padding: EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              Icon(
                                Icons.lock_outline,
                                size: 14,
                              ),
                              SizedBox(width: 4),
                              Text(
                                '仅自己可见',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                menu,
              ],
            ),
            const SizedBox(height: 16),
            if (post.content.trim().isNotEmpty)
              Text(
                post.content,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            if (post.imageUrls.isNotEmpty) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 220,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: post.imageUrls.length,
                  separatorBuilder: (context, index) {
                    return const SizedBox(width: 8);
                  },
                  itemBuilder: (context, index) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        post.imageUrls[index],
                        width: 260,
                        height: 220,
                        fit: BoxFit.cover,
                      ),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                StreamBuilder<bool>(
                  stream: postService.watchIsLiked(post.id),
                  initialData: false,
                  builder: (context, snapshot) {
                    final isLiked = snapshot.data ?? false;

                    return IconButton(
                      tooltip: isLiked ? '取消点赞' : '点赞',
                      onPressed: onToggleLike,
                      icon: Icon(
                        isLiked
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: isLiked ? Colors.red : null,
                      ),
                    );
                  },
                ),
                Text('${post.likeCount}'),
                const SizedBox(width: 12),
                IconButton(
                  tooltip: '查看评论',
                  onPressed: onOpenDetail,
                  icon: const Icon(
                    Icons.chat_bubble_outline,
                  ),
                ),
                TextButton(
                  onPressed: onOpenDetail,
                  child: const Text('评论'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime dateTime) {
    final local = dateTime.toLocal();

    final year = local.year.toString();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');

    return '$year-$month-$day $hour:$minute';
  }
}