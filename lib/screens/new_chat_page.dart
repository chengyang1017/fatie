import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/chat_service.dart';
import 'chat_room_page.dart';

class NewChatPage extends StatefulWidget {
  const NewChatPage({super.key});

  @override
  State<NewChatPage> createState() =>
      _NewChatPageState();
}

class _NewChatPageState extends State<NewChatPage> {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final ChatService _chatService = ChatService();

  String? _openingUserId;

  String _getUserName(Map<String, dynamic> data) {
    final username = data['username']?.toString().trim();

    if (username != null && username.isNotEmpty) {
      return username;
    }

    final displayName =
        data['displayName']?.toString().trim();

    if (displayName != null && displayName.isNotEmpty) {
      return displayName;
    }

    final email = data['email']?.toString().trim();

    if (email != null && email.isNotEmpty) {
      return email;
    }

    return '未知用户';
  }

  Future<void> _openChat({
    required String otherUserId,
    required String otherUserName,
  }) async {
    if (_openingUserId != null) {
      return;
    }

    setState(() {
      _openingUserId = otherUserId;
    });

    try {
      final chatId =
          await _chatService.createOrGetChat(
        otherUserId: otherUserId,
        otherUserName: otherUserName,
      );

      if (!mounted) return;

      await Navigator.pushReplacement<void, void>(
        context,
        MaterialPageRoute(
          builder: (context) => ChatRoomPage(
            chatId: chatId,
            otherUserName: otherUserName,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('创建聊天失败：$e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _openingUserId = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = _chatService.currentUserId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('选择聊天对象'),
      ),
      body: StreamBuilder<
          QuerySnapshot<Map<String, dynamic>>>(
        stream: _firestore
            .collection('users')
            .snapshots(),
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
                  '加载用户失败\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final users = (snapshot.data?.docs ?? [])
              .where(
                (document) =>
                    document.id != currentUserId,
              )
              .toList();

          users.sort((first, second) {
            final firstName =
                _getUserName(first.data());

            final secondName =
                _getUserName(second.data());

            return firstName.compareTo(secondName);
          });

          if (users.isEmpty) {
            return const Center(
              child: Text('暂时没有其他用户'),
            );
          }

          return ListView.separated(
            itemCount: users.length,
            separatorBuilder: (context, index) {
              return const Divider(height: 1);
            },
            itemBuilder: (context, index) {
              final userDocument = users[index];
              final userName =
                  _getUserName(userDocument.data());

              final isOpening =
                  _openingUserId == userDocument.id;

              return ListTile(
                leading: CircleAvatar(
                  child: Text(
                    userName.isEmpty
                        ? '?'
                        : userName[0].toUpperCase(),
                  ),
                ),
                title: Text(userName),
                trailing: isOpening
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(
                        Icons.chevron_right,
                      ),
                onTap: _openingUserId != null
                    ? null
                    : () {
                        _openChat(
                          otherUserId: userDocument.id,
                          otherUserName: userName,
                        );
                      },
              );
            },
          );
        },
      ),
    );
  }
}