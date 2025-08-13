import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_words/core/firebase_providers.dart';
import 'package:open_words/features/users/data/user_repository.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final TextEditingController _nicknameController = TextEditingController();
  String? _status;

  @override
  void dispose() {
    _nicknameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(firebaseAuthProvider);
    final userRepo = ref.watch(userRepositoryProvider);
    final uid = auth.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('내 정보')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('나의 닉네임', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          TextField(
            controller: _nicknameController,
            decoration: const InputDecoration(
              hintText: '닉네임을 입력하세요',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: uid == null
                ? null
                : () async {
                    final ok = await userRepo.setNickname(uid: uid, nickname: _nicknameController.text.trim());
                    setState(() => _status = ok ? '저장되었습니다' : '이미 사용 중인 닉네임입니다');
                  },
            child: const Text('저장'),
          ),
          if (_status != null) ...[
            const SizedBox(height: 8),
            Text(_status!, style: TextStyle(color: _status == '저장되었습니다' ? Colors.green : Colors.red)),
          ],
          const SizedBox(height: 24),
          const Text('내가 기여한 단어', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('작성자 기반 조회는 데모에서는 생략되었습니다.'),
        ],
      ),
    );
  }
} 