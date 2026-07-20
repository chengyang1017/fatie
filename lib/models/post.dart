import 'package:cloud_firestore/cloud_firestore.dart';

class Post {
  final String id;
  final String authorId;
  final String authorName;
  final String content;
  final DateTime createdAt;
  final int likeCount;
  final bool isPrivate;
  final List<String> imageUrls;

  const Post({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.content,
    required this.createdAt,
    required this.likeCount,
    this.isPrivate = false,
    required this.imageUrls,
  });

  factory Post.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    if (data == null) {
      throw StateError('帖子数据不存在：${document.id}');
    }

    final createdAt = data['createdAt'];

    final rawImageUrls =
    data['imageUrls'] as List<dynamic>? ?? const [];

    return Post(
      id: document.id,
      authorId: data['authorId'] as String? ?? '',
      authorName: data['authorName'] as String? ?? '未知用户',
      content: data['content'] as String? ?? '',
      createdAt: createdAt is Timestamp
          ? createdAt.toDate()
          : DateTime.now(),
      likeCount: data['likeCount'] as int? ?? 0,
      isPrivate: data['isPrivate'] as bool? ?? false,
      imageUrls: rawImageUrls
      .whereType<String>()
      .toList(),
    );
  }
}