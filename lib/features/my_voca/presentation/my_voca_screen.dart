import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:open_words/core/firebase_providers.dart';
import 'package:open_words/features/users/data/user_repository.dart';
import 'package:open_words/features/words/data/word_repository.dart';

class MyVocaScreen extends ConsumerWidget {
  const MyVocaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(firebaseAuthProvider);
    final userRepo = ref.watch(userRepositoryProvider);
    final wordRepo = ref.watch(wordRepositoryProvider);
    final uid = auth.currentUser?.uid;

    if (uid == null) {
      return const Scaffold(body: Center(child: Text('로그인이 필요합니다.')));
    }

    final userAsync = ref.watch(StreamProvider((ref) => userRepo.streamUser(uid)));

    return Scaffold(
      appBar: AppBar(title: const Text('내 단어장')),
      body: userAsync.when(
        data: (data) {
          final dynamic raw = data == null ? null : (data['myWords'] ?? data['mywords']);
          final ids = (raw is List)
              ? raw.map((e) => e.toString()).toList()
              : <String>[];
          if (ids.isEmpty) return const Center(child: Text('단어가 없습니다.'));
          return ListView.separated(
            itemCount: ids.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final wordId = ids[index];
              return StreamBuilder(
                stream: wordRepo.streamWordById(wordId),
                builder: (context, snapshot) {
                  final word = snapshot.data;
                  if (word == null) return ListTile(title: Text(wordId));
                  return ListTile(
                    title: Text(word.word),
                    subtitle: Text(word.meanings.isNotEmpty ? word.meanings.first.meaning : ''),
                    onTap: () => context.go('/word/${word.id}'),
                  );
                },
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('오류: $e')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // TODO: start quiz for words in list
        },
        icon: const Icon(Icons.quiz_outlined),
        label: const Text('퀴즈 시작하기'),
      ),
    );
  }
} 