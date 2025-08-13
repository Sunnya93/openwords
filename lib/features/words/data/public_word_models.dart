import 'package:cloud_firestore/cloud_firestore.dart';

class Meaning {
  final String meaningId;
  final String meaning;
  final String addedByUserId;
  final String addedByNickname;
  final int votes;
  final Timestamp createdAt;

  Meaning({
    required this.meaningId,
    required this.meaning,
    required this.addedByUserId,
    required this.addedByNickname,
    required this.votes,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'meaningId': meaningId,
        'meaning': meaning,
        'addedByUserId': addedByUserId,
        'addedByNickname': addedByNickname,
        'votes': votes,
        'createdAt': createdAt,
      };

  factory Meaning.fromMap(Map<String, dynamic> map) => Meaning(
        meaningId: map['meaningId'] as String,
        meaning: map['meaning'] as String,
        addedByUserId: map['addedByUserId'] as String,
        addedByNickname: map['addedByNickname'] as String,
        votes: (map['votes'] ?? 0) as int,
        createdAt: (map['createdAt'] as Timestamp?) ?? Timestamp.now(),
      );
}

class ExampleSentence {
  final String sentenceId;
  final String sentence;
  final String translation;
  final String addedByUserId;
  final String addedByNickname;
  final int votes;
  final Timestamp createdAt;

  ExampleSentence({
    required this.sentenceId,
    required this.sentence,
    required this.translation,
    required this.addedByUserId,
    required this.addedByNickname,
    required this.votes,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'sentenceId': sentenceId,
        'sentence': sentence,
        'translation': translation,
        'addedByUserId': addedByUserId,
        'addedByNickname': addedByNickname,
        'votes': votes,
        'createdAt': createdAt,
      };

  factory ExampleSentence.fromMap(Map<String, dynamic> map) => ExampleSentence(
        sentenceId: map['sentenceId'] as String,
        sentence: map['sentence'] as String,
        translation: map['translation'] as String,
        addedByUserId: map['addedByUserId'] as String,
        addedByNickname: map['addedByNickname'] as String,
        votes: (map['votes'] ?? 0) as int,
        createdAt: (map['createdAt'] as Timestamp?) ?? Timestamp.now(),
      );
}

class PublicWord {
  final String id; // {language_code}_{word}
  final String word;
  final String language;
  final List<Meaning> meanings;
  final List<ExampleSentence> exampleSentences;
  final String createdByUserId;
  final Timestamp createdAt;
  final Timestamp lastUpdatedAt;

  PublicWord({
    required this.id,
    required this.word,
    required this.language,
    required this.meanings,
    required this.exampleSentences,
    required this.createdByUserId,
    required this.createdAt,
    required this.lastUpdatedAt,
  });

  Map<String, dynamic> toMap() => {
        'word': word,
        'language': language,
        'meanings': meanings.map((m) => m.toMap()).toList(),
        'exampleSentences': exampleSentences.map((e) => e.toMap()).toList(),
        'createdByUserId': createdByUserId,
        'createdAt': createdAt,
        'lastUpdatedAt': lastUpdatedAt,
      };

  factory PublicWord.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return PublicWord(
      id: doc.id,
      word: data['word'] as String? ?? '',
      language: data['language'] as String? ?? 'en',
      meanings: ((data['meanings'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map((m) => Meaning.fromMap(m))
          .toList(),
      exampleSentences: ((data['exampleSentences'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map((e) => ExampleSentence.fromMap(e))
          .toList(),
      createdByUserId: data['createdByUserId'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?) ?? Timestamp.now(),
      lastUpdatedAt: (data['lastUpdatedAt'] as Timestamp?) ?? Timestamp.now(),
    );
  }
}

class WordComment {
  final String id;
  final String userId;
  final String nickname;
  final String commentText;
  final int votes;
  final Timestamp createdAt;

  WordComment({
    required this.id,
    required this.userId,
    required this.nickname,
    required this.commentText,
    required this.votes,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'nickname': nickname,
        'commentText': commentText,
        'votes': votes,
        'createdAt': createdAt,
      };

  factory WordComment.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return WordComment(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      nickname: data['nickname'] as String? ?? '',
      commentText: data['commentText'] as String? ?? '',
      votes: (data['votes'] ?? 0) as int,
      createdAt: (data['createdAt'] as Timestamp?) ?? Timestamp.now(),
    );
  }
} 