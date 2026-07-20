import 'package:flutter/material.dart';

import '../models/post.dart';
import '../services/auth_service.dart';
import '../services/post_service.dart';
import 'create_post_page.dart';
import 'notification.dart';
import 'post_detail_page.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/post_card.dart';

enum _PostMenuAction {
  togglePrivacy,
  delete,
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final PostService _postService = PostService();
  final AuthService _authService = AuthService();

  Widget _buildPostMenu(Post post) {
  final currentUserId =
      FirebaseAuth.instance.currentUser?.uid;

  final isOwner =
      currentUserId != null &&
      currentUserId == post.authorId;

  if (!isOwner) {
    return IconButton(
      tooltip: '更多',
      onPressed: () {
        // 以后可加入举报、收藏。
      },
      icon: const Icon(Icons.more_horiz),
    );
  }

  return PopupMenuButton<_PostMenuAction>(
    tooltip: '帖子设置',
    onSelected: (action) {
      _handlePostMenuAction(action, post);
    },
    itemBuilder: (context) {
      return [
        PopupMenuItem(
          value: _PostMenuAction.togglePrivacy,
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
          value: _PostMenuAction.delete,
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

Future<void> _handlePostMenuAction(
  _PostMenuAction action,
  Post post,
) async {
  switch (action) {
    case _PostMenuAction.togglePrivacy:
      await _togglePostPrivacy(post);
      break;

    case _PostMenuAction.delete:
      await _confirmDeletePost(post);
      break;
  }
}

Future<void> _togglePostPrivacy(Post post) async {
  final newPrivateState = !post.isPrivate;

  try {
    await _postService.setPostPrivacy(
      postId: post.id,
      isPrivate: newPrivateState,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          newPrivateState
              ? '帖子已设为私享'
              : '帖子已设为公开',
        ),
      ),
    );
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('修改帖子权限失败：$e'),
      ),
    );
  }
}

Future<void> _confirmDeletePost(Post post) async {
  final shouldDelete = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('删除帖子'),
        content: const Text(
          '帖子、点赞、评论和相关通知都会被删除，确定继续吗？',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('删除'),
          ),
        ],
      );
    },
  );

  if (shouldDelete != true || !mounted) {
    return;
  }

  try {
    await _postService.deletePost(post.id);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('帖子已删除'),
      ),
    );
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('删除帖子失败：$e'),
      ),
    );
  }
}

  Future<void> _logout() async {
    try {
      await _authService.logout();

      // 不需要 Navigator。
      // AuthGate 会监听到退出状态并自动显示 AuthPage。
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('退出失败：$e'),
        ),
      );
    }
  }

  Future<void> _openCreatePostPage() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) => const CreatePostPage(),
      ),
    );
  }

  // String _formatDate(DateTime dateTime) {
  //   final local = dateTime.toLocal();

  //   final year = local.year.toString();
  //   final month = local.month.toString().padLeft(2, '0');
  //   final day = local.day.toString().padLeft(2, '0');
  //   final hour = local.hour.toString().padLeft(2, '0');
  //   final minute = local.minute.toString().padLeft(2, '0');

  //   return '$year-$month-$day $hour:$minute';
  // }

//   Widget _buildPostCard(Post post) {
//     final authorName = post.authorName.trim();
//     final firstCharacter =
//         authorName.isEmpty ? '?' : authorName[0].toUpperCase();

//     return Card(
//       margin: EdgeInsets.zero,
//       child: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Row(
//               children: [
//                 CircleAvatar(
//                   child: Text(firstCharacter),
//                 ),
//                 const SizedBox(width: 12),
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment:
//                         CrossAxisAlignment.start,
//                     children: [
//                       Text(
//                         post.authorName,
//                         style: const TextStyle(
//                           fontWeight: FontWeight.bold,
//                         ),
//                       ),
//                       Text(
//                         _formatDate(post.createdAt),
//                         style: Theme.of(context)
//                             .textTheme
//                             .bodySmall,
//                       ),

//                       if (post.isPrivate)
//                         const Padding(
//                           padding: EdgeInsets.only(top: 4),
//                           child: Row(
//                             children: [
//                               Icon(
//                                 Icons.lock_outline,
//                                 size: 14,
//                               ),
//                               SizedBox(width: 4),
//                               Text(
//                                 '仅自己可见',
//                                 style: TextStyle(
//                                   fontSize: 12,
//                                   color: Colors.grey,
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                     ],
//                   ),
//                 ),
//                 // IconButton(
//                 //   onPressed: () {
//                 //     // 以后可以加入举报、收藏、删除菜单。
//                 //   },
//                 //   icon: const Icon(Icons.more_horiz),
//                 // ),
//                 _buildPostMenu(post),
//               ],
//             ),
//             const SizedBox(height: 16),
//             // Text(
//             //   post.content,
//             //   style: Theme.of(context).textTheme.bodyLarge,
//             // ),
//             // const SizedBox(height: 12),
//             if (post.content.trim().isNotEmpty)
//   Text(
//     post.content,
//     style: Theme.of(context).textTheme.bodyLarge,
//   ),

// if (post.imageUrls.isNotEmpty) ...[
//   const SizedBox(height: 12),

//   SizedBox(
//     height: 220,
//     child: ListView.separated(
//       scrollDirection: Axis.horizontal,
//       itemCount: post.imageUrls.length,
//       separatorBuilder: (context, index) {
//         return const SizedBox(width: 8);
//       },
//       itemBuilder: (context, index) {
//         return ClipRRect(
//           borderRadius: BorderRadius.circular(12),
//           child: Image.network(
//             post.imageUrls[index],
//             width: 260,
//             height: 220,
//             fit: BoxFit.cover,
//             loadingBuilder: (
//               context,
//               child,
//               loadingProgress,
//             ) {
//               if (loadingProgress == null) {
//                 return child;
//               }

//               return const SizedBox(
//                 width: 260,
//                 height: 220,
//                 child: Center(
//                   child: CircularProgressIndicator(),
//                 ),
//               );
//             },
//             errorBuilder: (
//               context,
//               error,
//               stackTrace,
//             ) {
//               return const SizedBox(
//                 width: 260,
//                 height: 220,
//                 child: Center(
//                   child: Icon(
//                     Icons.broken_image_outlined,
//                   ),
//                 ),
//               );
//             },
//           ),
//         );
//       },
//     ),
//   ),
// ],

// const SizedBox(height: 12),
//             //点赞和评论
//             Row(
//               children: [
//                 StreamBuilder<bool>(
//                   stream: _postService.watchIsLiked(post.id),
//                   initialData: false,
//                   builder: (context, snapshot) {
//                     final isLiked = snapshot.data ?? false;

//                     return IconButton(
//                       tooltip: isLiked ? '取消点赞' : '点赞',
//                       onPressed: () => _toggleLike(post),
//                       icon: Icon(
//                         isLiked
//                             ? Icons.favorite
//                             : Icons.favorite_border,
//                         color: isLiked ? Colors.red : null,
//                       ),
//                     );
//                   },
//                 ),
//                 Text('${post.likeCount}'),
//                 const SizedBox(width: 12),
//                 IconButton(
//                   tooltip: '查看评论',
//                   onPressed: () => _openPostDetailPage(post),
//                   icon: const Icon(
//                     Icons.chat_bubble_outline,
//                   ),
//                 ),
//                 TextButton(
//                   onPressed: () => _openPostDetailPage(post),
//                   child: const Text('评论'),
//                 ),
//               ],
//             ),
//           ],
//         ),
//       ),
//     );
//   }

  Widget _buildPostList() {
    return StreamBuilder<List<Post>>(
      stream: _postService.watchPosts(),
      builder: (context, snapshot) {
        if (snapshot.connectionState ==
                ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 64,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '加载帖子失败\n${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        final posts = snapshot.data ?? [];

        if (posts.isEmpty) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.article_outlined,
                  size: 72,
                  color: Colors.grey,
                ),
                SizedBox(height: 16),
                Text('暂时还没有帖子'),
                SizedBox(height: 8),
                Text('点击右下角按钮发布第一篇帖子'),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: posts.length,
          separatorBuilder: (context, index) {
            return const SizedBox(height: 12);
          },
          itemBuilder: (context, index) {
            //return _buildPostCard(posts[index]);
            final post = posts[index];

            return PostCard(
              post: post,
              menu: _buildPostMenu(post),
              onToggleLike: () => _toggleLike(post),
              onOpenDetail: () => _openPostDetailPage(post),
            );
          },
        );
      },
    );
  }

  Future<void> _toggleLike(Post post) async {
  try {
    await _postService.toggleLike(post.id);
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('点赞失败：$e'),
      ),
    );
  }
}

Future<void> _openPostDetailPage(Post post) async {
  await Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (context) => PostDetailPage(
        post: post,
      ),
    ),
  );
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('帖子'),
        actions: [
          IconButton(
            tooltip: '通知',
            onPressed: () {
              Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      const NotificationPage(),
                ),
              );
            },
icon: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance
        .collection('users')
        .doc(FirebaseAuth.instance.currentUser!.uid)
        .collection('notifications')
        .where('isRead', isEqualTo: false)
        .limit(1)
        .snapshots(),
    builder: (context, snapshot) {
      final hasUnread =
          snapshot.hasData && snapshot.data!.docs.isNotEmpty;

      return Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(Icons.notifications_outlined),

          if (hasUnread)
            const Positioned(
              top: -1,
              right: -1,
              child: CircleAvatar(
                radius: 4,
                backgroundColor: Colors.red,
              ),
            ),
        ],
      );
    },
  ),          ),
          IconButton(
            tooltip: '退出登录',
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: _buildPostList(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreatePostPage,
        icon: const Icon(Icons.edit),
        label: const Text('发布'),
      ),
    );
  }
}