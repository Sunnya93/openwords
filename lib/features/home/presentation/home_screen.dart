import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:open_words/features/home/providers.dart';
import 'package:open_words/core/firebase_providers.dart';
import 'package:open_words/features/words/data/word_repository.dart';
import 'package:open_words/core/firebase_bootstrap.dart';
import 'package:open_words/features/users/data/user_repository.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _controller.text.trim();
    final searchAsync = ref.watch(searchPrefixProvider((prefix: query, language: null)));
    final recentAsync = ref.watch(recentWordsProvider(null));
    final auth = ref.watch(firebaseAuthProvider);
    final repo = ref.watch(wordRepositoryProvider);
    final userRepo = ref.watch(userRepositoryProvider);

    final uid = auth.currentUser?.uid;
    final userAsync = uid == null
        ? const AsyncValue.data(null)
        : ref.watch(StreamProvider((ref) => userRepo.streamUser(uid)));
    final nickname = userAsync.maybeWhen(
      data: (d) => (d?['nickname'] as String?)?.trim() ?? '',
      orElse: () => '',
    );

    return Scaffold(
      appBar: AppBar(title: Text(nickname.isEmpty ? '오픈 단어장' : '오픈 단어장 ($nickname)')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _controller,
              decoration: InputDecoration(
                hintText: '단어를 검색하세요...',
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                suffixIcon: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          setState(() => _controller.clear());
                        },
                        icon: const Icon(Icons.clear),
                      ),
              ),
              onChanged: (value) => setState(() {}),
            ),
          ),
          if (query.isNotEmpty)
            Expanded(
              child: searchAsync.when(
                data: (items) => ListView.separated(
                  itemCount: items.length + 1,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return ListTile(
                        leading: const Icon(Icons.add_circle_outline),
                        title: Text("새로운 단어 '$query' 추가하기"),
                        onTap: () async {
                          try {
                            // Ensure Firebase is initialized and signed in
                            await initFirebase();
                            if (auth.currentUser == null) {
                              await auth.signInAnonymously();
                            }
                            final uid = auth.currentUser?.uid ?? 'anonymous';
                            final lang = 'en';
                            await repo.createWordIfMissing(word: query, language: lang, uid: uid);
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('단어가 생성되었습니다.')),
                            );
                            context.go('/word/${lang}_$query');
                          } catch (e) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('생성 실패: $e')),
                            );
                          }
                        },
                      );
                    }
                    final item = items[index - 1];
                    return ListTile(
                      title: Text(item.word),
                      subtitle: Text(item.meanings.isNotEmpty ? item.meanings.first.meaning : ''),
                      onTap: () => context.go('/word/${item.id}'),
                    );
                  },
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('검색 오류: $e')),
              ),
            )
          else ...[
            const Divider(),
            const Padding(
              padding: EdgeInsets.all(16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('최근 수정된 단어', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
            Expanded(
              child: recentAsync.when(
                data: (items) => ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return ListTile(
                      title: Text(item.word),
                      subtitle: Text(item.meanings.isNotEmpty ? item.meanings.first.meaning : ''),
                      onTap: () => context.go('/word/${item.id}'),
                    );
                  },
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('불러오기 오류: $e')),
              ),
            ),
          ],
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (i) {
          switch (i) {
            case 0:
              context.go('/');
              break;
            case 1:
              context.go('/my-voca');
              break;
            case 2:
              context.go('/profile');
              break;
          }
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: '홈'),
          NavigationDestination(icon: Icon(Icons.bookmark_border), selectedIcon: Icon(Icons.bookmark), label: '내 단어장'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: '내 정보'),
        ],
      ),
    );
  }
} 