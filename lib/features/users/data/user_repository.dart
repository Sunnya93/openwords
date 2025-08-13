import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_words/core/firebase_providers.dart';

final userRepositoryProvider = Provider<UserRepository>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return UserRepository(firestore: firestore);
});

class UserRepository {
  UserRepository({required this.firestore});
  final FirebaseFirestore firestore;

  DocumentReference<Map<String, dynamic>> userDoc(String uid) => firestore.collection('users').doc(uid);

  Stream<Map<String, dynamic>?> streamUser(String uid) => userDoc(uid).snapshots().map((d) => d.data());

  Future<void> ensureUserDoc(String uid) async {
    final doc = userDoc(uid);
    await doc.set({
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<bool> setNickname({required String uid, required String nickname}) async {
    final nicknameRef = firestore.collection('nicknames').doc(nickname);
    final userRef = userDoc(uid);

    return firestore.runTransaction<bool>((tx) async {
      final existingNickname = await tx.get(nicknameRef);
      if (existingNickname.exists) {
        final data = existingNickname.data() as Map<String, dynamic>;
        if (data['userId'] != uid) {
          return false; // already taken by someone else
        }
      }
      tx.set(userRef, {'nickname': nickname, 'createdAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
      tx.set(nicknameRef, {'userId': uid});
      return true;
    });
  }
} 