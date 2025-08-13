import 'dart:io' show Platform;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb, kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class Env {
  static String getString(String key, {String fallback = ''}) => dotenv.env[key] ?? fallback;
  static bool getBool(String key, {bool fallback = false}) {
    final v = dotenv.env[key]?.toLowerCase();
    if (v == 'true' || v == '1' || v == 'yes') return true;
    if (v == 'false' || v == '0' || v == 'no') return false;
    return fallback;
  }
}

class EnvFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    final projectId = Env.getString('FIREBASE_PROJECT_ID', fallback: 'open_words');
    final apiKey = Env.getString('FIREBASE_API_KEY', fallback: 'dev-api-key');
    final senderId = Env.getString('FIREBASE_MESSAGING_SENDER_ID', fallback: '000000000000');
    final storageBucket = Env.getString('FIREBASE_STORAGE_BUCKET', fallback: '$projectId.appspot.com');

    if (kIsWeb) {
      return FirebaseOptions(
        apiKey: apiKey,
        appId: Env.getString('FIREBASE_WEB_APP_ID', fallback: '1:000000000000:web:dev'),
        messagingSenderId: senderId,
        projectId: projectId,
        authDomain: '$projectId.firebaseapp.com',
        storageBucket: storageBucket,
        measurementId: Env.getString('FIREBASE_MEASUREMENT_ID', fallback: 'G-DEV0000000'),
      );
    }
    if (Platform.isAndroid) {
      return FirebaseOptions(
        apiKey: apiKey,
        appId: Env.getString('FIREBASE_ANDROID_APP_ID', fallback: '1:000000000000:android:dev'),
        messagingSenderId: senderId,
        projectId: projectId,
        storageBucket: storageBucket,
      );
    }
    if (Platform.isIOS || Platform.isMacOS) {
      return FirebaseOptions(
        apiKey: apiKey,
        appId: Env.getString('FIREBASE_IOS_APP_ID', fallback: '1:000000000000:ios:dev'),
        messagingSenderId: senderId,
        projectId: projectId,
        iosBundleId: Env.getString('FIREBASE_IOS_BUNDLE_ID', fallback: 'com.example.open_words'),
        storageBucket: storageBucket,
      );
    }
    return FirebaseOptions(
      apiKey: apiKey,
      appId: Env.getString('FIREBASE_WINDOWS_APP_ID', fallback: '1:000000000000:windows:dev'),
      messagingSenderId: senderId,
      projectId: projectId,
      storageBucket: storageBucket,
    );
  }
}

Future<void> initFirebase({bool? useEmulator}) async {
  bool initialized = false;
  try {
    await Firebase.initializeApp(options: EnvFirebaseOptions.currentPlatform).timeout(const Duration(seconds: 5));
    initialized = true;
  } catch (e) {
    debugPrint('[Firebase] initializeApp skipped: $e');
  }

  if (!initialized) {
    return;
  }

  final emulator = useEmulator ?? Env.getBool('USE_FIREBASE_EMULATOR', fallback: kDebugMode);
  if (emulator) {
    var fsHost = Env.getString('FIRESTORE_EMULATOR_HOST', fallback: 'localhost');
    var authHost = Env.getString('AUTH_EMULATOR_HOST', fallback: 'localhost');
    final fsPort = int.tryParse(Env.getString('FIRESTORE_EMULATOR_PORT', fallback: '8080')) ?? 8080;
    final authPort = int.tryParse(Env.getString('AUTH_EMULATOR_PORT', fallback: '9099')) ?? 9099;

    if (!kIsWeb && Platform.isAndroid) {
      if (fsHost == 'localhost') fsHost = '10.0.2.2';
      if (authHost == 'localhost') authHost = '10.0.2.2';
    }

    try {
      FirebaseFirestore.instance.useFirestoreEmulator(fsHost, fsPort);
    } catch (e) {
      debugPrint('[Firebase] Firestore emulator wiring skipped: $e');
    }
    try {
      FirebaseAuth.instance.useAuthEmulator(authHost, authPort);
    } catch (e) {
      debugPrint('[Firebase] Auth emulator wiring skipped: $e');
    }
  }

  try {
    if (FirebaseAuth.instance.currentUser == null) {
      await FirebaseAuth.instance.signInAnonymously().timeout(const Duration(seconds: 5));
    }
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      // Ensure users/{uid} exists with userId field for nickname lookup by userId
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set({
            'userId': uid,
            'createdAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true))
          .timeout(const Duration(seconds: 5));
    }
  } catch (e) {
    debugPrint('[Firebase] Anonymous sign-in/user doc ensure skipped: $e');
  }
} 