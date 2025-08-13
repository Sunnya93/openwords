import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_words/core/firebase_providers.dart';
import 'package:open_words/features/words/data/public_word_models.dart';
import 'package:open_words/common/utils/id_generator.dart';

final wordRepositoryProvider = Provider<WordRepository>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return WordRepository(firestore: firestore);
});

class WordRepository {
  WordRepository({required this.firestore});
  final FirebaseFirestore firestore;

  CollectionReference<Map<String, dynamic>> get _words => firestore.collection('publicWords');

  Future<void> createWordIfMissing({required String word, required String language, required String uid}) async {
    final id = '${language}_${word}';
    final doc = _words.doc(id);
    await firestore.runTransaction((tx) async {
      final snap = await tx.get(doc);
      if (!snap.exists) {
        tx.set(doc, {
          'word': word,
          'language': language,
          'meanings': [],
          'exampleSentences': [],
          'createdByUserId': uid,
          'createdAt': FieldValue.serverTimestamp(),
          'lastUpdatedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  Stream<List<PublicWord>> streamRecentWords({String? language, int limit = 5}) {
    Query<Map<String, dynamic>> query = _words.orderBy('lastUpdatedAt', descending: true);
    if (language != null && language.isNotEmpty) {
      query = _words.where('language', isEqualTo: language).orderBy('lastUpdatedAt', descending: true);
    }
    return query.limit(limit).snapshots().map((s) => s.docs.map(PublicWord.fromDoc).toList());
  }

  Stream<List<PublicWord>> streamSearchByPrefix({required String prefix, String? language, int limit = 10}) {
    if (prefix.isEmpty) return const Stream.empty();
    final end = '$prefix\uf8ff';
    Query<Map<String, dynamic>> query = _words
        .where('word', isGreaterThanOrEqualTo: prefix)
        .where('word', isLessThanOrEqualTo: end)
        .orderBy('word');
    if (language != null && language.isNotEmpty) {
      query = _words
          .where('language', isEqualTo: language)
          .where('word', isGreaterThanOrEqualTo: prefix)
          .where('word', isLessThanOrEqualTo: end)
          .orderBy('word');
    }
    return query.limit(limit).snapshots().map((s) => s.docs.map(PublicWord.fromDoc).toList());
  }

  Stream<PublicWord?> streamWordById(String wordId) {
    return _words.doc(wordId).snapshots().map((d) => d.exists ? PublicWord.fromDoc(d) : null);
  }

  Future<void> toggleMyWord({required String userId, required String wordId, required bool add}) async {
    final userDoc = firestore.collection('users').doc(userId);
    await firestore.runTransaction((tx) async {
      final snap = await tx.get(userDoc);
      final data = (snap.data() ?? <String, dynamic>{});
      final List myWords = (data['myWords'] as List?) ?? [];
      final has = myWords.contains(wordId);
      if (add && !has) {
        myWords.add(wordId);
      } else if (!add && has) {
        myWords.remove(wordId);
      }
      tx.set(userDoc, {
        'myWords': myWords,
        'createdAt': data['createdAt'] ?? FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  Future<void> addMeaning({
    required String wordId,
    required String meaning,
    required String addedByUserId,
    required String addedByNickname,
  }) async {
    final docRef = _words.doc(wordId);
    await firestore.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      final data = snap.data() ?? <String, dynamic>{};
      final List meanings = (data['meanings'] as List?)?.toList() ?? [];
      meanings.add({
        'meaningId': IdGenerator.newId(),
        'meaning': meaning,
        'addedByUserId': addedByUserId,
        'addedByNickname': addedByNickname,
        'votes': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
      tx.set(docRef, {
        'meanings': meanings,
        'lastUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  Future<void> addExampleSentence({
    required String wordId,
    required String sentence,
    required String translation,
    required String addedByUserId,
    required String addedByNickname,
  }) async {
    final docRef = _words.doc(wordId);
    await firestore.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      final data = snap.data() ?? <String, dynamic>{};
      final List examples = (data['exampleSentences'] as List?)?.toList() ?? [];
      examples.add({
        'sentenceId': IdGenerator.newId(),
        'sentence': sentence,
        'translation': translation,
        'addedByUserId': addedByUserId,
        'addedByNickname': addedByNickname,
        'votes': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
      tx.set(docRef, {
        'exampleSentences': examples,
        'lastUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  Future<void> voteMeaning({required String wordId, required String meaningId, required int delta}) async {
    assert(delta == 1 || delta == -1);
    final docRef = _words.doc(wordId);
    await firestore.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      final data = snap.data() ?? <String, dynamic>{};
      final List meanings = (data['meanings'] as List?)?.toList() ?? [];
      final index = meanings.indexWhere((m) => m['meaningId'] == meaningId);
      if (index == -1) return;
      final currentVotes = (meanings[index]['votes'] ?? 0) as int;
      meanings[index]['votes'] = currentVotes + delta;
      tx.update(docRef, {'meanings': meanings});
    });
  }

  Future<void> voteSentence({required String wordId, required String sentenceId, required int delta}) async {
    assert(delta == 1 || delta == -1);
    final docRef = _words.doc(wordId);
    await firestore.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      final data = snap.data() ?? <String, dynamic>{};
      final List examples = (data['exampleSentences'] as List?)?.toList() ?? [];
      final index = examples.indexWhere((e) => e['sentenceId'] == sentenceId);
      if (index == -1) return;
      final currentVotes = (examples[index]['votes'] ?? 0) as int;
      examples[index]['votes'] = currentVotes + delta;
      tx.update(docRef, {'exampleSentences': examples});
    });
  }

  Stream<List<WordComment>> streamComments(String wordId) {
    return _words
        .doc(wordId)
        .collection('comments')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(WordComment.fromDoc).toList());
  }

  Future<void> addComment({required String wordId, required String userId, required String nickname, required String commentText}) async {
    await _words.doc(wordId).collection('comments').add({
      'userId': userId,
      'nickname': nickname,
      'commentText': commentText,
      'votes': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
} 