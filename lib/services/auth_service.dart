import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user.dart';

import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

class AuthService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  AuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,

  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance;
  //给个人资料调用了，那边就不用写firebase逻辑，本来有很多firebase逻辑和自己定义的乱取八糟
  User? get currentUser => _auth.currentUser;

  Stream<User?> authStateChanges() {
    return _auth.authStateChanges();
  }

  Future<void> register({
    required String username,
    required String email,
    required String password,
  }) async {
    UserCredential? credential;

    try {
      credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user;

      if (user == null) {
        throw StateError('注册成功，但没有取得用户资料');
      }

      await user.updateDisplayName(username.trim());

      // await _firestore.collection('users').doc(user.uid).set({
      //   'uid': user.uid,
      //   'username': username.trim(),
      //   'email': email.trim(),
      //   'createdAt': FieldValue.serverTimestamp(),
      //   'updatedAt': FieldValue.serverTimestamp(),
      // });

      final appUser = AppUser(
        id: user.uid,
        username: username.trim(),
        email: email.trim(),
      );

      await _firestore
          .collection('users')
          .doc(appUser.id)
          .set(appUser.toCreateMap());
    } catch (_) {
      // 如果 Auth 创建成功，但 Firestore 用户资料创建失败，
      // 尝试删除刚刚创建的 Auth 账号，避免产生残缺账号。
      try {
        await credential?.user?.delete();
      } catch (_) {}

      rethrow;
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> logout() async {
    await _auth.signOut();
  }

  Future<AppUser?> getUser(String uid) async {
  final document =
      await _firestore.collection('users').doc(uid).get();

  if (!document.exists) {
    return null;
  }

  return AppUser.fromDocument(document);
}

Stream<AppUser?> watchUser(String uid) {
  return _firestore
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((document) {
    if (!document.exists) {
      return null;
    }

    return AppUser.fromDocument(document);
  });
}
Future<void> updateAvatar({
  required Uint8List bytes,
  String? contentType,
}) async {
  final user = _auth.currentUser;

  if (user == null) {
    throw StateError('用户尚未登录');
  }

  final avatarReference = _storage
      .ref()
      .child(
        'user_avatars/${user.uid}/avatar',
      );

  await avatarReference.putData(
    bytes,
    SettableMetadata(
      contentType:
          contentType ?? 'image/jpeg',
    ),
  );

  final downloadUrl =
      await avatarReference.getDownloadURL();

  await _firestore
      .collection('users')
      .doc(user.uid)
      .update({
    'photoUrl': downloadUrl,
    'updatedAt':
        FieldValue.serverTimestamp(),
  });

  await user.updatePhotoURL(downloadUrl);
}
}