import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_words/features/words/data/public_word_models.dart';
import 'package:open_words/features/words/data/word_repository.dart';

final recentWordsProvider = StreamProvider.family<List<PublicWord>, String?>(
  (ref, language) {
    final repo = ref.watch(wordRepositoryProvider);
    return repo.streamRecentWords(language: language, limit: 5);
  },
);

final searchPrefixProvider = StreamProvider.family.autoDispose<List<PublicWord>, ({String prefix, String? language})>(
  (ref, args) {
    final repo = ref.watch(wordRepositoryProvider);
    return repo.streamSearchByPrefix(prefix: args.prefix, language: args.language, limit: 10);
  },
); 