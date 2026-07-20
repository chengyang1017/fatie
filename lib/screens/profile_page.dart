//import 'package:cloud_firestore/cloud_firestore.dart';
//import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/user.dart';
import '../models/post.dart';
import '../services/auth_service.dart';
import '../services/post_service.dart';
import '../widgets/post_card.dart';
import 'post_detail_page.dart';
import '../widgets/post_menu_button.dart';
import 'package:image_picker/image_picker.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});


 @override
  State<ProfilePage> createState() {
    return _ProfilePageState();
  }
}

class _ProfilePageState extends State<ProfilePage> {
  // static final AuthService _authService =
  //   AuthService();

  // static final PostService _postService =
  //     PostService();

  final AuthService _authService =
    AuthService();

  final PostService _postService =
      PostService();

  final ImagePicker _imagePicker =
    ImagePicker();

  bool _isUploadingAvatar = false;

  Future<void> _changeAvatar() async {
  if (_isUploadingAvatar) {
    return;
  }

  try {
    final selectedImage =
        await _imagePicker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 85,
    );

    if (selectedImage == null) {
      return;
    }

    setState(() {
      _isUploadingAvatar = true;
    });

    final bytes =
        await selectedImage.readAsBytes();

    await _authService.updateAvatar(
      bytes: bytes,
      contentType: selectedImage.mimeType,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(
      const SnackBar(
        content: Text('头像更换成功'),
      ),
    );
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        content: Text('更换头像失败：$e'),
      ),
    );
  } finally {
    if (mounted) {
      setState(() {
        _isUploadingAvatar = false;
      });
    }
  }
}
  //static final PostService _postService = PostService();

  Future<void> _togglePostPrivacy(
    BuildContext context,
    Post post,
  ) async {
    final newPrivateState = !post.isPrivate;

    try {
      await _postService.setPostPrivacy(
        postId: post.id,
        isPrivate: newPrivateState,
      );

      if (!context.mounted) return;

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
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('修改帖子权限失败：$e'),
        ),
      );
    }
  }

  Future<void> _confirmDeletePost(
    BuildContext context,
    Post post,
  ) async {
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

    if (shouldDelete != true || !context.mounted) {
      return;
    }

    try {
      await _postService.deletePost(post.id);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('帖子已删除'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('删除帖子失败：$e'),
        ),
      );
    }
  }
  Future<void> _toggleLike(
    BuildContext context,
    Post post,
  ) async {
    try {
      await _postService.toggleLike(post.id);
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('点赞失败：$e'),
        ),
      );
    }
  }

  Future<void> _openPostDetailPage(
    BuildContext context,
    Post post,
  ) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) {
          return PostDetailPage(
            post: post,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // final auth = FirebaseAuth.instance;
    // final firestore = FirebaseFirestore.instance;
    // final user = auth.currentUser;

    final user = _authService.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('用户尚未登录'),
        ),
      );
    }

    // final userReference = firestore
    //     .collection('users')
    //     .doc(user.uid);

    // final postsQuery = firestore
    //     .collection('posts')
    //     .where(
    //       'authorId',
    //       isEqualTo: user.uid,
    //     )
    //     .orderBy(
    //       'createdAt',
    //       descending: true,
    //     );
    //-------------------------------
    // 因为这些查询现在分别放进了：

    // _authService.watchUser()

    // 和：

    // _postService.watchUserPosts()

    return Scaffold(
      appBar: AppBar(
        title: const Text('个人主页'),
      ),
      body: StreamBuilder<AppUser?>(
        stream: _authService.watchUser(user.uid),
      // StreamBuilder<
      //     DocumentSnapshot<Map<String, dynamic>>>(
      //   stream: userReference.snapshots(),
        builder: (context, userSnapshot) {
          if (userSnapshot.hasError) {
            return Center(
              child: Text(
                '读取用户资料失败：${userSnapshot.error}',
              ),
            );
          }

          if (userSnapshot.connectionState ==
                  ConnectionState.waiting &&
              !userSnapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          // final userData = userSnapshot.data?.data();

          // final username =
          //     userData?['username'] as String?;

          // final nickname =
          //     userData?['nickname'] as String?;

          // final bio =
          //     userData?['bio'] as String?;

          // final avatarUrl =
          //     userData?['avatarUrl'] as String?;

          final appUser = userSnapshot.data;

          // final displayName =
          //     nickname?.trim().isNotEmpty == true
          //         ? nickname!.trim()
          //         : username?.trim().isNotEmpty == true
          //             ? username!.trim()
          //             : user.displayName?.trim().isNotEmpty ==
          //                     true
          //                 ? user.displayName!.trim()
          //                 : user.email ?? '未知用户';


          final displayName =
              appUser?.username.trim().isNotEmpty == true
                  ? appUser!.username.trim()
                  : user.displayName ??
                      user.email ??
                      '未知用户';


          return StreamBuilder<List<Post>>(
            stream: _postService.watchUserPosts(user.uid,),
          // StreamBuilder<
          //     QuerySnapshot<Map<String, dynamic>>>(
          //   stream: postsQuery.snapshots(),
            builder: (context, postSnapshot) {
              if (postSnapshot.hasError) {
                return Center(
                  child: Text(
                    '读取帖子失败：${postSnapshot.error}',
                  ),
                );
              }

              if (postSnapshot.connectionState ==
                      ConnectionState.waiting &&
                  !postSnapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              // final postDocuments =
              //     postSnapshot.data?.docs ??
              //         <
              //             QueryDocumentSnapshot<
              //                 Map<String, dynamic>>>[];

              // final posts = postDocuments
              //     .map(Post.fromDocument)
              //     .toList();

              final posts = postSnapshot.data ?? [];

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // _buildProfileHeader(
                  //   context: context,
                  //   displayName: displayName,
                  //   username: username,
                  //   email: user.email,
                  //   bio: bio,
                  //   avatarUrl: avatarUrl,
                  // ),
                  _buildProfileHeader(
                      context: context,
                      displayName: displayName,
                      username: appUser?.username,
                      email: appUser?.email ?? user.email,
                      bio: null,
                      avatarUrl: appUser?.photoUrl,
                      onAvatarTap: _changeAvatar,
                      isUploadingAvatar: _isUploadingAvatar,
                    ),
                  const SizedBox(height: 16),
                  _buildStatistics(
                    postCount: posts.length,
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    '我的帖子',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (posts.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: 40,
                      ),
                      child: Center(
                        child: Text('你还没有发布帖子'),
                      ),
                    )
                  else
                    ...posts.map(
                      (post) {
                        return Padding(
                          padding: const EdgeInsets.only(
                            bottom: 12,
                          ),
                          child: PostCard(
                            post: post,
                            menu: PostMenuButton(
                            post: post,
                            onTogglePrivacy: () {
                              _togglePostPrivacy(context, post,);
                            },
                            onDelete: () {
                              _confirmDeletePost(context, post,);
                            },
                          ),
                            onToggleLike: () {
                              _toggleLike(
                                context,
                                post,
                              );
                            },
                            onOpenDetail: () {
                              _openPostDetailPage(
                                context,
                                post,
                              );
                            },
                          ),
                        );
                      },
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildProfileHeader({
    required BuildContext context,
    required String displayName,
    required String? username,
    required String? email,
    required String? bio,
    required String? avatarUrl,
    required VoidCallback onAvatarTap,
    required bool isUploadingAvatar,
  }) {
    final normalizedAvatarUrl = avatarUrl?.trim();

    final ImageProvider<Object>? avatarImage =
        normalizedAvatarUrl != null &&
                normalizedAvatarUrl.isNotEmpty
            ? NetworkImage(normalizedAvatarUrl)
            : null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // CircleAvatar(
            //   radius: 48,
            //   backgroundImage: avatarImage,
            //   child: avatarImage == null
            //       ? const Icon(
            //           Icons.person,
            //           size: 50,
            //         )
            //       : null,
            // ),

            GestureDetector(
  onTap: isUploadingAvatar
      ? null
      : onAvatarTap,
  child: Stack(
    clipBehavior: Clip.none,
    children: [
      CircleAvatar(
        radius: 48,
        backgroundImage: avatarImage,
        child: avatarImage == null
            ? const Icon(
                Icons.person,
                size: 50,
              )
            : null,
      ),

      if (isUploadingAvatar)
        const CircleAvatar(
          radius: 48,
          backgroundColor: Colors.black45,
          child: CircularProgressIndicator(),
        ),

      Positioned(
        right: -2,
        bottom: -2,
        child: CircleAvatar(
          radius: 16,
          child: Icon(
            isUploadingAvatar
                ? Icons.hourglass_top
                : Icons.camera_alt,
            size: 17,
          ),
        ),
      ),
    ],
  ),
),
            const SizedBox(height: 14),
            Text(
              displayName,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (username != null &&
                username.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                '@${username.trim()}',
                style: TextStyle(
                  color: Colors.grey.shade600,
                ),
              ),
            ],
            if (email != null &&
                email.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                email,
                style: TextStyle(
                  color: Colors.grey.shade600,
                ),
              ),
            ],
            if (bio != null &&
                bio.trim().isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                bio.trim(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.5,
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  // 跳转到编辑资料页面。
                },
                icon: const Icon(
                  Icons.edit_outlined,
                ),
                label: const Text('编辑资料'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatistics({
    required int postCount,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: 18,
        ),
        child: Row(
          children: [
            Expanded(
              child: _buildStatisticItem(
                value: '$postCount',
                label: '帖子',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatisticItem({
    required String value,
    required String label,
  }) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }
}