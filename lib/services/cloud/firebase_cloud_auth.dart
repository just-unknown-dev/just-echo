import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import '../../firebase_options.dart';
import 'cloud_auth.dart';
import 'cloud_support.dart';

/// Email/password and Google sign-in through Firebase Auth.
class FirebaseCloudAuth implements CloudAuth {
  FirebaseAuth get _auth => FirebaseAuth.instance;
  StreamSubscription<User?>? _sub;
  bool _googleReady = false;

  @override
  bool get available => true;

  @override
  bool get googleAvailable => CloudSupport.google;

  @override
  final Signal<CloudUser?> user = Signal<CloudUser?>(null);

  @override
  Future<void> start() async {
    user.value = _toUser(_auth.currentUser);
    _sub ??= _auth.userChanges().listen((u) => user.value = _toUser(u));
  }

  static CloudUser? _toUser(User? u) => u == null
      ? null
      : CloudUser(
          uid: u.uid,
          email: _text(u.email),
          displayName: _text(u.displayName),
          photoUrl: _webUrl(u.photoURL),
          providers: [for (final p in u.providerData) p.providerId],
        );

  // The desktop SDKs report missing profile fields as '' rather than null.
  static String? _text(String? s) => (s == null || s.trim().isEmpty) ? null : s.trim();

  static String? _webUrl(String? s) {
    final uri = Uri.tryParse(s?.trim() ?? '');
    return uri != null && uri.hasAuthority && (uri.scheme == 'https' || uri.scheme == 'http') ? uri.toString() : null;
  }

  @override
  Future<String?> signInWithEmail(String email, String password) => _guard(() async {
    await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
  });

  @override
  Future<String?> createAccount(String email, String password, {String? displayName}) => _guard(() async {
    final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
    final name = displayName?.trim();
    if (name != null && name.isNotEmpty) {
      await cred.user?.updateDisplayName(name);
    }
  });

  @override
  Future<String?> sendPasswordReset(String email) => _guard(() async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  });

  @override
  Future<String?> signInWithGoogle() async {
    if (!googleAvailable) return 'Google sign-in isn\'t available on this device. Use email instead.';
    try {
      if (kIsWeb) {
        await _auth.signInWithPopup(GoogleAuthProvider());
        return null;
      }
      await _initGoogle();
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) return 'Google didn\'t return a sign-in token. Please try again.';
      await _auth.signInWithCredential(GoogleAuthProvider.credential(idToken: idToken));
      return null;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled || e.code == GoogleSignInExceptionCode.interrupted) {
        return CloudAuth.cancelled;
      }
      debugPrint('Google sign-in failed: ${e.code} ${e.description}');
      return e.code == GoogleSignInExceptionCode.clientConfigurationError ||
              e.code == GoogleSignInExceptionCode.providerConfigurationError
          ? 'Google sign-in isn\'t set up correctly for this build. Use email for now.'
          : 'Google sign-in failed. Please try again.';
    } on FirebaseAuthException catch (e) {
      if (e.code == 'popup-closed-by-user' || e.code == 'cancelled-popup-request') return CloudAuth.cancelled;
      return _message(e);
    } catch (e) {
      debugPrint('Google sign-in error: $e');
      return 'Google sign-in failed. Please try again.';
    }
  }

  Future<void> _initGoogle() async {
    if (_googleReady) return;
    final apple = defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.macOS;
    // Android finds its web client id in google-services.json by itself.
    await GoogleSignIn.instance.initialize(clientId: apple ? DefaultFirebaseOptions.ios.iosClientId : null);
    _googleReady = true;
  }

  @override
  Future<void> signOut() async {
    if (_googleReady) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
    await _auth.signOut();
  }

  @override
  Future<String?> deleteAccount() => _guard(() async {
    final u = _auth.currentUser;
    if (u == null) return;
    await u.delete();
    if (_googleReady) {
      try {
        await GoogleSignIn.instance.disconnect();
      } catch (_) {}
    }
  });

  Future<String?> _guard(Future<void> Function() action) async {
    try {
      await action();
      return null;
    } on FirebaseAuthException catch (e) {
      return _message(e);
    } catch (e) {
      debugPrint('Auth error: $e');
      return 'Something went wrong. Please try again.';
    }
  }

  static String _message(FirebaseAuthException e) => switch (e.code) {
    'invalid-email' => 'That email address doesn\'t look right.',
    'user-disabled' => 'This account has been disabled.',
    'user-not-found' || 'wrong-password' || 'invalid-credential' || 'INVALID_LOGIN_CREDENTIALS' =>
      'Email or password is incorrect.',
    'email-already-in-use' => 'An account with this email already exists. Try signing in instead.',
    'weak-password' => 'Use at least 6 characters for your password.',
    'missing-password' => 'Enter your password.',
    'network-request-failed' => 'No connection. Check your internet and try again.',
    'too-many-requests' => 'Too many attempts. Wait a moment and try again.',
    'operation-not-allowed' => 'This sign-in method isn\'t turned on for Just Echo yet.',
    'account-exists-with-different-credential' =>
      'This email already uses a different sign-in method. Sign in that way instead.',
    'requires-recent-login' => 'For your security, sign out and sign in again, then try once more.',
    _ => e.message ?? 'Sign-in failed (${e.code}).',
  };
}
