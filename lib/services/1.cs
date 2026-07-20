Future<void> createComment(String content) async {
    final user = _auth.currentUser;

    if(user == null){
        throw StateError('用户未登录');
    }

    final tirmmedContent = content.text.trim();

    if(tirmmedContent.isEmpty){
        throw ArgumentError('评论不能为空');
    }

    if(trimmedComment > 5000){
        throw ArgumentError('字数不能超过5000');
    }

    final authorName = _getCurrentAuthorName();

    final postRefference = _post.collection('posts').doc(authorName);

    final commentRefference = postRefference.collection('comments').doc();

    await _firestore.runTransaction((transaction) async {
        final postDocument = await transaction.get(postRefference);

        if(!postDocument.exists){
            throw ArgumentError('帖子不存在');
        }

        final postData = postDocument.data();
        final postAuthorId = postData?['AuthorId'] as String?;

        Transaction.set(commentRefference, {
            'authorName': authorName,
            'authorId': user.uid,
                       : trimmedContent,
            'createdAt': FieldValue.serverTimestamp(),
        });

        if(postAuthorId != null && postAuthorId != user.uid){
            final notificationRefference = _firestore
                .collection('user')
                .doc(postAuthorId)
                .collection('notifications')
                .doc('comment_${commentRefference.id}');

            transaction.set(notificationRefference, {
                'type': 'comment',
                'senderId': user.uid,
                'senderName': authorName,
                'postId': postId,
                'commentId': commentReference.id,
                'title': '$authorName 评论了你的帖子',
                'description': trimmedContent,
                'isRead': false,
                'createdAt': FieldValue.serverTimestamp(),
            })
        }
    });
}

Future<void> sendMessage({required String chatId, required String text}) async {
        userId = currentUserId;
        trimmedContent = text.trim();
        
        if(trimmedContent.isEmpty){
            throw ArgumentError('评论不能为空');
        }
        if(trimmedContent > 5000){
            throw ArgumentError('字数不能大于5000');
        }
        final chatRefference = _chat.doc(chatId);

        final messageRefference = chatRefference.collection('messages').doc();

        final batch = _firestore.batch();

        batch.set(messageRefference,{
            'senderId': userId,
            'text': trimmedText,
            'createdAt': FieldValue.serverTimestamp(),
        });

        batch.update(chatRefference,{
            'lastMessage': trimmedText,
            'lastMessageAt': FieldValue.serverTimestamp(),
            'lastSender': userId,
        });

        await batch.commit();
}

Stream<List<ChatMessage>> watchMessage(chatId) {
    return _post
        .doc(chatId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .limit(30)
        .snapshots()
        .map(
            (snapshot) => snapshot.docs
            .map(ChatMessage.fromDocument)
            .tolist(),
        );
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


body: StreamBuilder<List<ChatRoom>>(
    stream: _chatService.watchChatRoom(),
    builder: (context, snapshot){
        if(snapshot.connectionState == connectionState.isWaiting && !snapshot.hasData){
            return Center(
                child: CircularProgressIndicator();
            )
        }

        if(snapshot.hasError){
            return Center(
                child: Padding(
                    padding: const EdgeInsets.all(24),
					child: Text(
						'jiazailiaotianshiabai\n$(snapshot.error}',
						textAlign: TextAlign.center,
					),
                )
            )
        }


        final rooms = snapshot.data ?? [];

        if(rooms.isEmpty){
            return Center(
			child: Column(
				children:[
					const Icon(
						Icons.chats_bubble_outline,
						size: 72,
						color: Colors.grey,
						),
						const SizedBox(height: 16),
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
            separatorBuilder: (context, index){
                return Divider(height: 1);
            }
            itemBuilder: (context, index){
                final room = rooms[index];
                final otherUserName = getOtherUserName(currentUserId);
                final firstCharactor = otherUserName.isEmpty ? '?' : otherUserName[0].toUpperCase();

                return ListTile(
                    leading: CircleAvatar(
                        child: Text(firstCharactor),
                    ),

                    title: Text(
                        otherUserName
                    )
                )
            }
        )
    }
)

Future<String> watchChatRoom({
    required String otherUserId,
    required String otherUserName,
}){
    final userId = currentUserId;

    if(userId == otherUserId){
        throw ArgumentError('不能和自己聊天');
    }
    final currentUserName = await _getCurrentUserName();
    final chatId = _buildChatId(userId, otherUserId);
    final chatRefference = _chat.doc(chatId);

    await _firestore.runTransaction((transaction) async{
        final chatDocument = await transaction.get(chatReference);

        if(chatDocument.exists){
            return;
        }

        transaction.set(chatReference, {
            'paticipantIds': [
                userId,
                otherUserId,
            ],
            'paticipantNames':{
                userId: currentUserName,
                otherUserId: otherUserName.trim().isEmpty ? '未知用户' : otherUserName.trim();
            },
            'lastMessage': '',
            'lastMessageAt': FieldValue.serverTimestamp(),
            'lastSenderId': null,
            'createdAt': FieldValue.serverTimestamp(),
        });
    });
    return chatId;
}

Stream<List<ChatMessage>> watchMessage(String chatId){
    return _chats.doc(chatId)
        .collection('messages')
        .orderBy('createdAt')
        .limit(100)
        .snapshots()
        .map(
            (snapshot) => snapshot.docs
                .map(ChatMessage.fromDocument)
                .tolist();
        );
}

Future<void> toggleLike(String postId) async{
    final user == _auth.currentUser;

    if(user == null){
        throw StateError('用户未登录');
    }

    final senderId = _getCurrentAuthorName();

    final postRefference = _post.doc(postId);

    final likeRefference = postRefference.collection('likes').doc(user.uid);

    await _firestore.runTransaction((transaction) async {
        final postDocument = await transaction.get(postRefference);
        final likeDocument = await transaction.get(likeRefference);

        if(!postDocument.exists){
            throw ArgumentError('帖子不存在');
        }

        final postData = postDocument.data();
        final postAuthorId = postData?['authorId'] as String?;
        final currentLikeCount = (postData?['likeCount'] as num?)?.toInt() : 0;

        final notificationRefference = postAuthorId != null && postAuthorId != user.uid
            ? _firestore
                .collection('users')
                .doc(postAuthorId)
                .collection('notifications')
                .doc('like_${postId}_${user.uid}')
            : null;

        if(!likeRefference.isEmpty){
            transaction.delete(likeRefference);
            transaction.update(postRefference,{
                'likeCount': currentLikeCount > 0 ? currentLikeCount - 1 : 0;
            });

            if(notificationRefference!=null){
                transaction.delete(notificationRefference);
            }
        }else{
            transaction.set(likeRefference,{
                'userId': user.uid,
                'createdAt': FieldValue.serverTimestamp(),
            });

            transaction.update(postRefference,{
                'likeCount': currentLikeCount + 1;
            });

            if(notificationRefference != null){
                transaction.set(notificationRefference,{
                    'type': 'like',
                    'senderId': senderId,
                    'senderName': senderName,
                    'postId': postId,
                    'title': '$senderName 赞了你的帖子',
                    'description': '你收获了一个赞',
                    'isRead': false,
                    'createdAt': FieldValue.serverTimestamp(),
                });
            }
        }
    });
}

Future<void> deletePost(String postId) async{
    final user = _auth.currentUser;

    if(user == null){
        throw StateError('用户未登录');
    }

    final postRefference = _post.doc(postId);

    final postDocument = postRefference.get();

    if(!postDocument.exists){
        StateError('帖子不存在');
    }

    final postData = postDocument.data();
    final postAuthorId = postData?['authorId'] as String?;

    await deleteQueryDocuments(
        postRefference.collection('comments');
    )

    await deleteQueryDocuments(
        postRefference.collection('likes');
    )

    await deleteQueryDocuments(
        _firestore
            .collection('users')
            .doc(user.uid)
            .collection('notifications')
            .doc()
    );

    await postRefference.delete();
}

for(var index = 0, index < imageFiles.length; index++){
    final imagePath = 'post_images/${user.uid}/{post.Refference.id}/image_$image';
    final storageReference = _storage.ref().child(imagePath);

    await storageReference.putFile(
        imageFiles[index],
        SettableMetadata(
            contentType: 'image/jpeg',
        ),
    );

    final downloadUrl = await storageReference.getDownloadURL();

    imageUrls.add(downloadUrl);
    imagePaths.add(imagePath);
}