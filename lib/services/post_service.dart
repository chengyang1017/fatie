import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';

import '../models/post.dart';
import '../models/user.dart';
import '../models/comment.dart';

class PostService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final FirebaseStorage _storage;

  PostService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FirebaseStorage? storage,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _storage = storage ?? FirebaseStorage.instance;

  CollectionReference<Map<String, dynamic>> get _posts {
    return _firestore.collection('posts');
  }

  Stream<List<Post>> watchPosts() {
    final user = _auth.currentUser;

    if (user == null) {
      return Stream<List<Post>>.value(const []);
    }
    return _posts
        .where(
            Filter.or(
              Filter('isPrivate', isEqualTo: false),
              Filter('authorId', isEqualTo: user.uid),
            ),
          )
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(Post.fromDocument)
              .toList(),
        );
  }

  Future<void> createPost({
  required String content,
  bool isPrivate = false,
  List<File> imageFiles = const [],
}) async {
  final user = _auth.currentUser;

  if (user == null) {
    throw StateError('用户尚未登录');
  }

  final trimmedContent = content.trim();

  if (trimmedContent.isEmpty && imageFiles.isEmpty) {
    throw ArgumentError('帖子内容和照片不能同时为空');
  }

  if (trimmedContent.length > 1000) {
    throw ArgumentError('帖子内容不能超过1000个字符');
  }

  if (imageFiles.length > 9) {
    throw ArgumentError('每篇帖子最多上传 9 张照片');
  }

  // =========================================================
  // 旧版本：还没有 AppUser Model
  // 直接从 Firestore Map 中读取 username
  // =========================================================

  // final userDocument = await _firestore
  //     .collection('users')
  //     .doc(user.uid)
  //     .get();

  // final userData = userDocument.data();

  // final authorName =
  //     userData?['username'] as String? ??
  //     user.displayName ??
  //     user.email ??
  //     '未知用户';

  // await _posts.add({
  //   'authorId': user.uid,
  //   'authorName': authorName,
  //   'content': trimmedContent,
  //   'createdAt': FieldValue.serverTimestamp(),
  //   'likeCount': 0,
  // });

  // =========================================================
  // 新版本：加入 AppUser Model
  // Firestore Document → AppUser → 读取 username
  // =========================================================


  final authorName = await _getCurrentAuthorName();
  final postReference = _posts.doc();

  final imageUrls = <String>[];
  final imagePaths = <String>[];

  // final userDocument = await _firestore
  //     .collection('users')
  //     .doc(user.uid)
  //     .get();

  // AppUser? appUser;

  // if (userDocument.exists) {
  //   appUser = AppUser.fromDocument(userDocument);
  // }

  // final authorName = appUser?.username.isNotEmpty == true
  //     ? appUser!.username
  //     : user.displayName ?? user.email ?? '未知用户';

  // await _posts.add({
  //   'authorId': user.uid,
  //   'authorName': authorName,
  //   'content': trimmedContent,
  //   'createdAt': FieldValue.serverTimestamp(),
  //   'likeCount': 0,
  //   'isPrivate': isPrivate,
  // });

  try {
    for (var index = 0; index < imageFiles.length; index++) {
      final imagePath =
          'post_images/${user.uid}/${postReference.id}/image_$index';

      final storageReference = _storage.ref().child(imagePath);

      await storageReference.putFile(
        imageFiles[index],
        SettableMetadata(
          contentType: 'image/jpeg',
        ),
      );

      final downloadUrl =
          await storageReference.getDownloadURL();

      imageUrls.add(downloadUrl);
      imagePaths.add(imagePath);
    }

    await postReference.set({
      'authorId': user.uid,
      'authorName': authorName,
      'content': trimmedContent,
      'createdAt': FieldValue.serverTimestamp(),
      'likeCount': 0,
      'isPrivate': isPrivate,
      'imageUrls': imageUrls,
      'imagePaths': imagePaths,
    });
  } catch (e) {
    // Firestore 写入失败或部分图片上传失败时，清理已经上传的图片。
    for (final imagePath in imagePaths) {
      try {
        await _storage.ref().child(imagePath).delete();
      } catch (_) {
        // 清理失败不覆盖原始错误。
      }
    }

    rethrow;
  }
}

  Stream<Post?> watchPost(String postId) {
  return _posts.doc(postId).snapshots().map((document) {
    if (!document.exists) {
      return null;
    }

    return Post.fromDocument(document);
  });
}

Stream<bool> watchIsLiked(String postId) {
  final user = _auth.currentUser;

  if (user == null) {
    return Stream<bool>.value(false);
  }

  return _posts
      .doc(postId)
      .collection('likes')
      .doc(user.uid)
      .snapshots()
      .map((document) => document.exists);
}

Future<void> toggleLike(String postId) async {
  final user = _auth.currentUser;

  if (user == null) {
    throw StateError('用户尚未登录');
  }

  final senderName = await _getCurrentAuthorName();

  final postReference = _posts.doc(postId);

  final likeReference = postReference
      .collection('likes')
      .doc(user.uid);

  await _firestore.runTransaction((transaction) async {
    // 事务中先完成所有读取，再进行写入。
    final postDocument = await transaction.get(postReference);
    final likeDocument = await transaction.get(likeReference);

    if (!postDocument.exists) {
      throw StateError('帖子不存在');
    }

    final postData = postDocument.data();
    final postAuthorId = postData?['authorId'] as String?;

    final currentLikeCount =
        (postData?['likeCount'] as num?)?.toInt() ?? 0;

// 【点赞通知 3】
// 自己点赞自己的帖子时，不创建通知
final notificationReference =
    postAuthorId != null && postAuthorId != user.uid
        ? _firestore
            .collection('users')
            .doc(postAuthorId)
            .collection('notifications')
            .doc('like_${postId}_${user.uid}')
        : null;

        
    if (likeDocument.exists) {
      // 已经点过赞：取消点赞。
      transaction.delete(likeReference);
      transaction.update(postReference, {
        'likeCount':
            currentLikeCount > 0 ? currentLikeCount - 1 : 0,
      });
        // 【点赞通知 5】取消点赞时删除对应通知
        if (notificationReference != null) {
          transaction.delete(notificationReference);
        }

    } else {
      // 尚未点赞：添加点赞。
      transaction.set(likeReference, {
        'userId': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      transaction.update(postReference, {
        'likeCount': currentLikeCount + 1,
      });
        // 【点赞通知 4】创建点赞通知
  if (notificationReference != null) {
    transaction.set(notificationReference, {
      'type': 'like',
      'senderId': user.uid,
      'senderName': senderName,
      'postId': postId,
      'title': '$senderName 点赞了你的帖子',
      'description': '你的帖子获得了一个新点赞',
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
    }
  });
}

Stream<List<Comment>> watchComments(String postId) {
  return _posts
      .doc(postId)
      .collection('comments')
      .orderBy('createdAt')
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map(Comment.fromDocument)
            .toList(),
      );
}

Future<void> createComment({
  required String postId,
  required String content,
}) async {
  final user = _auth.currentUser;

  if (user == null) {
    throw StateError('用户尚未登录');
  }

  final trimmedContent = content.trim();

  if (trimmedContent.isEmpty) {
    throw ArgumentError('评论内容不能为空');
  }

  if (trimmedContent.length > 500) {
    throw ArgumentError('评论不能超过 500 个字符');
  }

  final authorName = await _getCurrentAuthorName();

  // await _posts
  //     .doc(postId)
  //     .collection('comments')
  //     .add({
  //   'authorId': user.uid,
  //   'authorName': authorName,
  //   'content': trimmedContent,
  //   'createdAt': FieldValue.serverTimestamp(),
  // });

  final postReference = _posts.doc(postId);
  final commentReference =
      postReference.collection('comments').doc();

  await _firestore.runTransaction((transaction) async {
    final postDocument =
        await transaction.get(postReference);

    if (!postDocument.exists) {
      throw StateError('帖子不存在');
    }

    // 【评论通知 1】取得帖子作者 UID
final postData = postDocument.data();
final postAuthorId = postData?['authorId'] as String?;

    transaction.set(commentReference, {
      'authorId': user.uid,
      'authorName': authorName,
      'content': trimmedContent,
      'createdAt': FieldValue.serverTimestamp(),
    });
    // 【评论通知 2】
// 自己评论自己的帖子时，不创建通知
if (postAuthorId != null && postAuthorId != user.uid) {
  final notificationReference = _firestore
      .collection('users')
      .doc(postAuthorId)
      .collection('notifications')
      .doc('comment_${commentReference.id}');

  transaction.set(notificationReference, {
    'type': 'comment',
    'senderId': user.uid,
    'senderName': authorName,
    'postId': postId,
    'commentId': commentReference.id,
    'title': '$authorName 评论了你的帖子',
    'description': trimmedContent,
    'isRead': false,
    'createdAt': FieldValue.serverTimestamp(),
  });
}
  });
}

Future<String> _getCurrentAuthorName() async {
  final user = _auth.currentUser;

  if (user == null) {
    throw StateError('用户尚未登录');
  }

  final userDocument = await _firestore
      .collection('users')
      .doc(user.uid)
      .get();

  if (userDocument.exists) {
    final appUser = AppUser.fromDocument(userDocument);
    final username = appUser.username.trim();

    if (username.isNotEmpty) {
      return username;
    }
  }

  final displayName = user.displayName?.trim();

  if (displayName != null && displayName.isNotEmpty) {
    return displayName;
  }

  return user.email ?? '未知用户';
}

Future<void> setPostPrivacy({
  required String postId,
  required bool isPrivate,
}) async {
  final user = _auth.currentUser;

  if (user == null) {
    throw StateError('用户尚未登录');
  }

  final postReference = _posts.doc(postId);

  await _firestore.runTransaction((transaction) async {
    final postDocument =
        await transaction.get(postReference);

    if (!postDocument.exists) {
      throw StateError('帖子不存在');
    }

    final postData = postDocument.data();
    final postAuthorId =
        postData?['authorId'] as String?;

    if (postAuthorId != user.uid) {
      throw StateError('你只能修改自己的帖子');
    }

    transaction.update(postReference, {
      'isPrivate': isPrivate,
      //'updatedAt': FieldValue.serverTimestamp(),
    });
  });
}

Future<void> _deleteQueryDocuments(
  Query<Map<String, dynamic>> query,
) async {
  while (true) {
    final snapshot = await query.limit(400).get();

    if (snapshot.docs.isEmpty) {
      return;
    }

    final batch = _firestore.batch();

    for (final document in snapshot.docs) {
      batch.delete(document.reference);
    }

    await batch.commit();
  }
}

Future<void> deletePost(String postId) async {
  final user = _auth.currentUser;

  if (user == null) {
    throw StateError('用户尚未登录');
  }

  final postReference = _posts.doc(postId);
  final postDocument = await postReference.get();

  if (!postDocument.exists) {
    throw StateError('帖子不存在');
  }

  final postData = postDocument.data();
  final postAuthorId =
      postData?['authorId'] as String?;

      final rawImagePaths =
          postData?['imagePaths'] as List<dynamic>? ??
          const [];

      final imagePaths =
          rawImagePaths.whereType<String>().toList();

  if (postAuthorId != user.uid) {
    throw StateError('你只能删除自己的帖子');
  }

  // 删除点赞记录。
  await _deleteQueryDocuments(
    postReference.collection('likes'),
  );

  // 删除评论。
  await _deleteQueryDocuments(
    postReference.collection('comments'),
  );

  // 删除当前帖子产生的通知。
  await _deleteQueryDocuments(
    _firestore
        .collection('users')
        .doc(user.uid)
        .collection('notifications')
        .where('postId', isEqualTo: postId),
  );

  // 删除 Firebase Storage 中的帖子照片。
  for (final imagePath in imagePaths) {
    try {
      await _storage.ref().child(imagePath).delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') {
        rethrow;
      }
    }
  }
  // 最后删除帖子本身。
  await postReference.delete();
}

Stream<List<Post>> watchUserPosts(String userId) {
  return _posts
      .where(
        'authorId',
        isEqualTo: userId,
      )
      .orderBy(
        'createdAt',
        descending: true,
      )
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map(Post.fromDocument)
            .toList(),
      );
}
}