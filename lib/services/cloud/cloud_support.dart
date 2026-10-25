import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';

/// Where optional cloud features can run.
class CloudSupport {
  /// Firebase runs on Android, iOS, macOS, web and Windows (not Linux).
  static bool get firebase =>
      kIsWeb ||
      switch (defaultTargetPlatform) {
        TargetPlatform.android || TargetPlatform.iOS || TargetPlatform.macOS || TargetPlatform.windows => true,
        _ => false,
      };

  /// Google sign-in: not offered on Windows (the plugin doesn't support it).
  static bool get google =>
      kIsWeb ||
      switch (defaultTargetPlatform) {
        TargetPlatform.android || TargetPlatform.iOS || TargetPlatform.macOS => true,
        _ => false,
      };

  /// Point the app at the local Firebase emulators:
  /// `--dart-define=FIREBASE_EMULATOR=true` (host defaults to localhost).
  static const useEmulator = bool.fromEnvironment('FIREBASE_EMULATOR');
  static const emulatorHost = String.fromEnvironment('FIREBASE_EMULATOR_HOST', defaultValue: 'localhost');

  /// Starts Firebase. Returns false (and the app stays fully offline) if the
  /// platform isn't supported or Firebase can't start.
  static Future<bool> start() async {
    if (!firebase) return false;
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)
          .timeout(const Duration(seconds: 20));
      if (useEmulator) {
        await FirebaseAuth.instance.useAuthEmulator(emulatorHost, 9099);
        FirebaseFirestore.instance.useFirestoreEmulator(emulatorHost, 8080);
      }
      return true;
    } catch (e) {
      debugPrint('Cloud features unavailable: $e');
      return false;
    }
  }
}
