import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_words/features/words/data/public_word_models.dart';
import 'package:open_words/features/words/data/word_repository.dart';
import 'package:open_words/features/users/data/user_repository.dart';

final wordByIdProvider = StreamProvider.family<PublicWord?, String>((ref, wordId) {
  final repo = ref.watch(wordRepositoryProvider);
  return repo.streamWordById(wordId);
});

final userDocByUidProvider = StreamProvider.family<Map<String, dynamic>?, String>((ref, uid) {
  final repo = ref.watch(userRepositoryProvider);
  return repo.streamUser(uid);
});

final commentsByWordProvider = StreamProvider.family<List<WordComment>, String>((ref, wordId) {
  final repo = ref.watch(wordRepositoryProvider);
  return repo.streamComments(wordId);
});
