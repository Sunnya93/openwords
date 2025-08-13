import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:open_words/core/firebase_providers.dart';
import 'package:open_words/features/home/presentation/home_screen.dart';
import 'package:open_words/features/word_detail/presentation/word_detail_screen.dart';
import 'package:open_words/features/profile/presentation/profile_screen.dart';
import 'package:open_words/features/my_voca/presentation/my_voca_screen.dart';
import 'package:open_words/core/firebase_bootstrap.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

final goRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const HomeScreen(),
        routes: [
          GoRoute(
            path: 'word/:wordId',
            builder: (context, state) {
              final wordId = state.pathParameters['wordId']!;
              return WordDetailScreen(wordId: wordId);
            },
          ),
          GoRoute(
            path: 'profile',
            builder: (context, state) => const ProfileScreen(),
          ),
          GoRoute(
            path: 'my-voca',
            builder: (context, state) => const MyVocaScreen(),
          ),
        ],
      ),
    ],
  );
});

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: 'local.env');
  await initFirebase();
  runApp(const ProviderScope(child: OpenWordsApp()));
}

class OpenWordsApp extends ConsumerWidget {
  const OpenWordsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(goRouterProvider);
    return MaterialApp.router(
      title: '오픈 단어장',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.dark,
      ),
      routerConfig: router,
    );
  }
}
