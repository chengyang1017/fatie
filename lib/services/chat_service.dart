import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/chat_message.dart';
import '../models/chat_room.dart';

class ChatService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  ChatService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _chats {
    return _firestore.collection('chats');
  }

  String get currentUserId {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('用户尚未登录');
    }

    return user.uid;
  }

  String _buildChatId(String firstUserId, String secondUserId) {
    final userIds = [firstUserId, secondUserId]..sort();

    // 加入第一个 UID 的长度，避免不同 UID 组合产生相同字符串。
    return '${userIds[0].length}_${userIds[0]}_${userIds[1]}';
  }

  Future<String> _getCurrentUserName() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('用户尚未登录');
    }

    final userDocument = await _firestore
        .collection('users')
        .doc(user.uid)
        .get();

    final data = userDocument.data();

    final username = data?['username']?.toString().trim();

    if (username != null && username.isNotEmpty) {
      return username;
    }

    final displayName = user.displayName?.trim();

    if (displayName != null && displayName.isNotEmpty) {
      return displayName;
    }

    final email = user.email?.trim();

    if (email != null && email.isNotEmpty) {
      return email;
    }

    return '未知用户';
  }

  Stream<List<ChatRoom>> watchChatRooms() {
    final userId = currentUserId;

    return _chats
        .where(
          'participantIds',
          arrayContains: userId,
        )
        .snapshots()
        .map((snapshot) {
          final rooms = snapshot.docs
              .map(ChatRoom.fromDocument)
              .toList();

          // 先在客户端排序，避免目前还要建立复合索引。
          rooms.sort((first, second) {
            final firstTime = first.lastMessageAt ??
                DateTime.fromMillisecondsSinceEpoch(0);

            final secondTime = second.lastMessageAt ??
                DateTime.fromMillisecondsSinceEpoch(0);

            return secondTime.compareTo(firstTime);
          });

          return rooms;
        });
  }

  Future<String> createOrGetChat({
    required String otherUserId,
    required String otherUserName,
  }) async {
    final userId = currentUserId;

    if (userId == otherUserId) {
      throw ArgumentError('不能和自己聊天');
    }

    final currentUserName = await _getCurrentUserName();
    final chatId = _buildChatId(userId, otherUserId);
    final chatReference = _chats.doc(chatId);

    await _firestore.runTransaction((transaction) async {
      final chatDocument =
          await transaction.get(chatReference);

      // 已经存在就直接使用，不覆盖之前的消息资料。
      if (chatDocument.exists) {
        return;
      }

      transaction.set(chatReference, {
        'participantIds': [
          userId,
          otherUserId,
        ],
        'participantNames': {
          userId: currentUserName,
          otherUserId: otherUserName.trim().isEmpty
              ? '未知用户'
              : otherUserName.trim(),
        },
        'lastMessage': '',
        'lastMessageAt': FieldValue.serverTimestamp(),
        'lastSenderId': null,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });

    return chatId;
  }

  Stream<List<ChatMessage>> watchMessages(String chatId) {
    return _chats
        .doc(chatId)
        .collection('messages')
        .orderBy(
          'createdAt',
          descending: true,
        )
        .limit(100)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(ChatMessage.fromDocument)
              .toList(),
        );
  }

  Future<void> sendMessage({
    required String chatId,
    required String text,
  }) async {
    final userId = currentUserId;
    final trimmedText = text.trim();

    if (trimmedText.isEmpty) {
      throw ArgumentError('消息不能为空');
    }

    if (trimmedText.length > 2000) {
      throw ArgumentError('消息不能超过2000个字符');
    }

    final chatReference = _chats.doc(chatId);

    final messageReference = chatReference
        .collection('messages')
        .doc();

    final batch = _firestore.batch();

    batch.set(messageReference, {
      'senderId': userId,
      'text': trimmedText,
      'createdAt': FieldValue.serverTimestamp(),
    });

    batch.update(chatReference, {
      'lastMessage': trimmedText,
      'lastMessageAt': FieldValue.serverTimestamp(),
      'lastSenderId': userId,
    });

    await batch.commit();
  }
}