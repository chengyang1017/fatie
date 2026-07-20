import 'package:flutter/material.dart';

import '../models/chat_room.dart';
import '../services/chat_service.dart';
import 'chat_room_page.dart';
import 'new_chat_page.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final ChatService _chatService = ChatService();

  Future<void> _openNewChatPage() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) => const NewChatPage(),
      ),
    );
  }

  Future<void> _openChatRoom(ChatRoom room) async {
    final currentUserId = _chatService.currentUserId;

    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) => ChatRoomPage(
          chatId: room.id,
          otherUserName: room.getOtherUserName(
            currentUserId,
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime? dateTime) {
    if (dateTime == null) {
      return '';
    }

    final local = dateTime.toLocal();
    final now = DateTime.now();

    final isToday = local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;

    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');

    if (isToday) {
      return '$hour:$minute';
    }

    final month =
        local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');

    return '$month-$day';
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = _chatService.currentUserId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('聊天'),
        actions: [
          IconButton(
            tooltip: '发起聊天',
            onPressed: _openNewChatPage,
            icon: const Icon(
              Icons.add_comment_outlined,
            ),
          ),
        ],
      ),
      body: StreamBuilder<List<ChatRoom>>(
        stream: _chatService.watchChatRooms(),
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
                child: Text(
                  '加载聊天失败\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final rooms = snapshot.data ?? [];

          if (rooms.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.chat_bubble_outline,
                    size: 72,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  const Text('暂时还没有聊天'),
                  const SizedBox(height: 8),
                  const Text('点击右上角按钮发起聊天'),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _openNewChatPage,
                    icon: const Icon(Icons.add),
                    label: const Text('发起聊天'),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            itemCount: rooms.length,
            separatorBuilder: (context, index) {
              return const Divider(height: 1);
            },
            itemBuilder: (context, index) {
              final room = rooms[index];

              final otherUserName =
                  room.getOtherUserName(currentUserId);

              final firstCharacter =
                  otherUserName.isEmpty
                      ? '?'
                      : otherUserName[0].toUpperCase();

              return ListTile(
                leading: CircleAvatar(
                  child: Text(firstCharacter),
                ),
                title: Text(
                  otherUserName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  room.lastMessage.isEmpty
                      ? '还没有消息'
                      : room.lastMessage,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Text(
                  _formatDate(room.lastMessageAt),
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall,
                ),
                onTap: () => _openChatRoom(room),
              );
            },
          );
        },
      ),
    );
  }
}