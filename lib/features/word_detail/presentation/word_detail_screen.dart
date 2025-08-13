import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_words/features/words/data/word_repository.dart';
import 'package:open_words/core/firebase_providers.dart';
import 'package:open_words/features/users/data/user_repository.dart';
import 'package:open_words/features/word_detail/providers.dart';

class WordDetailScreen extends ConsumerStatefulWidget {
  const WordDetailScreen({super.key, required this.wordId});
  final String wordId;

  @override
  ConsumerState<WordDetailScreen> createState() => _WordDetailScreenState();
}

class _WordDetailScreenState extends ConsumerState<WordDetailScreen> {
  final TextEditingController _meaningController = TextEditingController();
  final TextEditingController _sentenceController = TextEditingController();
  final TextEditingController _translationController = TextEditingController();
  final TextEditingController _commentController = TextEditingController();

  @override
  void dispose() {
    _meaningController.dispose();
    _sentenceController.dispose();
    _translationController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  Future<String> _ensureUid(WidgetRef ref) async {
    final auth = ref.read(firebaseAuthProvider);
    if (auth.currentUser == null) {
      await auth.signInAnonymously();
    }
    return auth.currentUser?.uid ?? 'anonymous';
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(wordRepositoryProvider);
    final auth = ref.watch(firebaseAuthProvider);
    final userRepo = ref.watch(userRepositoryProvider);

    final wordAsync = ref.watch(wordByIdProvider(widget.wordId));

    final uid = auth.currentUser?.uid;
    final userAsync = uid == null ? const AsyncValue.data(null) : ref.watch(userDocByUidProvider(uid));

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.wordId.split('_').last),
        actions: [
          userAsync.when(
            data: (userData) {
              final myWords = (userData?['myWords'] as List?)?.cast<String>() ?? const [];
              final isSaved = myWords.contains(widget.wordId);
              return IconButton(
                icon: Icon(isSaved ? Icons.star : Icons.star_border),
                onPressed: uid == null
                    ? null
                    : () async {
                        await repo.toggleMyWord(userId: uid, wordId: widget.wordId, add: !isSaved);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(isSaved ? '내 단어장에서 제거됨' : '내 단어장에 추가됨')),
                        );
                      },
                tooltip: '내 단어장에 추가/삭제',
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ],
      ),
      body: wordAsync.when(
        data: (word) {
          if (word == null) {
            return const Center(child: Text('단어를 찾을 수 없습니다.'));
          }
          final sortedMeanings = [...word.meanings]..sort((a, b) => b.votes.compareTo(a.votes));
          final sortedExamples = [...word.exampleSentences]..sort((a, b) => b.votes.compareTo(a.votes));

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('뜻', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ...sortedMeanings.map((m) => ListTile(
                    leading: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(onPressed: () => repo.voteMeaning(wordId: word.id, meaningId: m.meaningId, delta: 1), icon: const Icon(Icons.thumb_up_alt_outlined)),
                        Text('${m.votes}'),
                        IconButton(onPressed: () => repo.voteMeaning(wordId: word.id, meaningId: m.meaningId, delta: -1), icon: const Icon(Icons.thumb_down_alt_outlined)),
                      ],
                    ),
                    title: Text(m.meaning),
                    subtitle: Text('추가한 사람: ${m.addedByNickname}'),
                  )),
              Align(
                alignment: Alignment.centerLeft,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    await showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('뜻 추가하기'),
                        content: TextField(
                          controller: _meaningController,
                          decoration: const InputDecoration(hintText: '뜻 입력'),
                        ),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context), child: const Text('취소')),
                          ElevatedButton(
                            onPressed: () async {
                              final text = _meaningController.text.trim();
                              if (text.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('뜻을 입력하세요')),
                                );
                                return;
                              }
                              try {
                                final uid = await _ensureUid(ref);
                                await repo.addMeaning(
                                  wordId: word.id,
                                  meaning: text,
                                  addedByUserId: uid,
                                  addedByNickname: 'guest',
                                );
                                _meaningController.clear();
                                if (context.mounted) Navigator.pop(context);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('뜻이 추가되었습니다')),
                                  );
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('추가 실패: $e')),
                                  );
                                }
                              }
                            },
                            child: const Text('확인'),
                          ),
                        ],
                      ),
                    );
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('뜻 추가하기'),
                ),
              ),
              const SizedBox(height: 24),
              const Text('예문', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ...sortedExamples.map((e) => ListTile(
                    leading: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(onPressed: () => repo.voteSentence(wordId: word.id, sentenceId: e.sentenceId, delta: 1), icon: const Icon(Icons.thumb_up_alt_outlined)),
                        Text('${e.votes}'),
                        IconButton(onPressed: () => repo.voteSentence(wordId: word.id, sentenceId: e.sentenceId, delta: -1), icon: const Icon(Icons.thumb_down_alt_outlined)),
                      ],
                    ),
                    title: Text(e.sentence),
                    subtitle: Text('${e.translation}  · 추가한 사람: ${e.addedByNickname}'),
                  )),
              Align(
                alignment: Alignment.centerLeft,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    await showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('예문 추가하기'),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextField(
                              controller: _sentenceController,
                              decoration: const InputDecoration(hintText: '예문'),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _translationController,
                              decoration: const InputDecoration(hintText: '번역문'),
                            ),
                          ],
                        ),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context), child: const Text('취소')),
                          ElevatedButton(
                            onPressed: () async {
                              final s = _sentenceController.text.trim();
                              final t = _translationController.text.trim();
                              if (s.isEmpty || t.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('예문과 번역문을 입력하세요')),
                                );
                                return;
                              }
                              try {
                                final uid = await _ensureUid(ref);
                                await repo.addExampleSentence(
                                  wordId: word.id,
                                  sentence: s,
                                  translation: t,
                                  addedByUserId: uid,
                                  addedByNickname: 'guest',
                                );
                                _sentenceController.clear();
                                _translationController.clear();
                                if (context.mounted) Navigator.pop(context);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('예문이 추가되었습니다')),
                                  );
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('추가 실패: $e')),
                                  );
                                }
                              }
                            },
                            child: const Text('확인'),
                          ),
                        ],
                      ),
                    );
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('예문 추가하기'),
                ),
              ),
              const SizedBox(height: 24),
              const Text('의견', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      decoration: const InputDecoration(
                        hintText: '댓글을 입력하세요',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () async {
                      final text = _commentController.text.trim();
                      if (text.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('댓글을 입력하세요')),
                        );
                        return;
                      }
                      try {
                        final uid = await _ensureUid(ref);
                        await repo.addComment(
                          wordId: word.id,
                          userId: uid,
                          nickname: 'guest',
                          commentText: text,
                        );
                        _commentController.clear();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('댓글이 추가되었습니다')),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('댓글 실패: $e')),
                          );
                        }
                      }
                    },
                    child: const Text('작성'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Consumer(builder: (context, ref, _) {
                final commentsAsync = ref.watch(commentsByWordProvider(word.id));
                return commentsAsync.when(
                  data: (comments) => Column(
                    children: comments
                        .map((c) => ListTile(
                              title: Text(c.nickname),
                              subtitle: Text(c.commentText),
                              trailing: Text('${c.votes}')
                            ))
                        .toList(),
                  ),
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('댓글 오류: $e')),
                );
              }),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('오류: $e')),
      ),
    );
  }
} 