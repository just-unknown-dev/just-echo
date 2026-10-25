import 'dart:async';

import 'package:just_echo/data/storage/session_repository.dart';
import 'package:just_echo/services/cloud/cloud_auth.dart';
import 'package:just_echo/services/cloud/remote_store.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

/// A shared in-memory "cloud". Server time is a counter, like Firestore's
/// server timestamps, independent of any device clock.
class InMemoryRemoteStore implements RemoteStore {
  final Map<String, Map<String, ({Map<String, dynamic> data, int serverAt})>> _docs = {};
  final Map<String, RemotePrefs> _prefs = {};
  final Map<String, StreamController<List<RemoteChange>>> _streams = {};
  int _serverClock = 1000;

  /// When true, every call fails like a dropped connection.
  bool offline = false;

  int get pushCount => _pushes;
  int _pushes = 0;

  Map<String, ({Map<String, dynamic> data, int serverAt})> docsFor(String uid) => _docs[uid] ?? const {};

  void _check() {
    if (offline) throw Exception('[cloud_firestore/unavailable] The service is currently unavailable.');
  }

  @override
  Future<void> push(String uid, List<SyncRecord> records) async {
    _check();
    _pushes++;
    final docs = _docs.putIfAbsent(uid, () => {});
    final changes = <RemoteChange>[];
    for (final r in records) {
      final serverAt = ++_serverClock;
      final data = SessionCodec.encode(r);
      docs[r.session.syncId] = (data: data, serverAt: serverAt);
      changes.add(SessionCodec.decode(r.session.syncId, data, serverAtMs: serverAt)!);
    }
    _streams[uid]?.add(changes);
  }

  @override
  Future<List<RemoteChange>> pull(String uid, {required int sinceMs}) async {
    _check();
    final entries = (_docs[uid] ?? const {}).entries.where((e) => e.value.serverAt > sinceMs).toList()
      ..sort((a, b) => a.value.serverAt.compareTo(b.value.serverAt));
    return [for (final e in entries) ?SessionCodec.decode(e.key, e.value.data, serverAtMs: e.value.serverAt)];
  }

  @override
  Stream<List<RemoteChange>> watch(String uid, {required int sinceMs}) =>
      _streams.putIfAbsent(uid, StreamController<List<RemoteChange>>.broadcast).stream;

  @override
  Future<RemotePrefs?> getPrefs(String uid) async {
    _check();
    return _prefs[uid];
  }

  @override
  Future<void> putPrefs(String uid, RemotePrefs prefs) async {
    _check();
    _prefs[uid] = prefs;
  }

  @override
  Future<void> deleteAll(String uid) async {
    _check();
    _docs.remove(uid);
    _prefs.remove(uid);
  }
}

/// Sign-in without Firebase: tests set [user] directly or call sign-in.
class FakeCloudAuth implements CloudAuth {
  @override
  bool get available => true;

  @override
  bool get googleAvailable => true;

  @override
  final Signal<CloudUser?> user = Signal<CloudUser?>(null);

  final Map<String, String> _accounts = {};

  @override
  Future<void> start() async {}

  @override
  Future<String?> signInWithEmail(String email, String password) async {
    if (_accounts[email] != password) return 'Email or password is incorrect.';
    user.value = CloudUser(uid: 'uid-$email', email: email);
    return null;
  }

  @override
  Future<String?> createAccount(String email, String password, {String? displayName}) async {
    if (_accounts.containsKey(email)) return 'An account with this email already exists.';
    _accounts[email] = password;
    user.value = CloudUser(uid: 'uid-$email', email: email, displayName: displayName);
    return null;
  }

  @override
  Future<String?> sendPasswordReset(String email) async => null;

  @override
  Future<String?> signInWithGoogle() async {
    user.value = const CloudUser(uid: 'uid-google', email: 'g@example.com', providers: ['google.com']);
    return null;
  }

  @override
  Future<void> signOut() async => user.value = null;

  @override
  Future<String?> deleteAccount() async {
    user.value = null;
    return null;
  }
}
