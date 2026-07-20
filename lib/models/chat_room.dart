import 'package:cloud_firestore/cloud_firestore.dart';

class ChatRoom {
  final String id;
  final List<String> participantIds;
  final Map<String, String> participantNames;
  final String lastMessage;
  final DateTime? lastMessageAt;
  final String? lastSenderId;

  const ChatRoom({
    required this.id,
    required this.participantIds,
    required this.participantNames,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.lastSenderId,
  });

  factory ChatRoom.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data() ?? {};

    final participantIds = <String>[];
    final rawParticipantIds = data['participantIds'];

    if (rawParticipantIds is List) {
      participantIds.addAll(
        rawParticipantIds.map((value) => value.toString()),
      );
    }

    final participantNames = <String, String>{};
    final rawParticipantNames = data['participantNames'];

    if (rawParticipantNames is Map) {
      rawParticipantNames.forEach((key, value) {
        participantNames[key.toString()] = value.toString();
      });
    }

    final rawLastMessageAt = data['lastMessageAt'];

    return ChatRoom(
      id: document.id,
      participantIds: participantIds,
      participantNames: participantNames,
      lastMessage: data['lastMessage'] as String? ?? '',
      lastMessageAt: rawLastMessageAt is Timestamp
          ? rawLastMessageAt.toDate()
          : null,
      lastSenderId: data['lastSenderId'] as String?,
    );
  }

  String? getOtherUserId(String currentUserId) {
    for (final participantId in participantIds) {
      if (participantId != currentUserId) {
        return participantId;
      }
    }

    return null;
  }

  String getOtherUserName(String currentUserId) {
    final otherUserId = getOtherUserId(currentUserId);

    if (otherUserId == null) {
      return '未知用户';
    }

    final name = participantNames[otherUserId]?.trim();

    if (name == null || name.isEmpty) {
      return '未知用户';
    }

    return name;
  }
}