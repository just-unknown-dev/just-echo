import 'package:cloud_firestore/cloud_firestore.dart';

import '../../data/storage/session_repository.dart';
import 'remote_store.dart';

/// Cloud Firestore layout:
///   users/{uid}                    { prefs: {...}, updatedAt }
///   users/{uid}/sessions/{syncId}  session document (see [SessionCodec])
///                                  + serverAt: server timestamp of the write
class FirestoreRemoteStore implements RemoteStore {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _user(String uid) => _db.collection('users').doc(uid);
  CollectionReference<Map<String, dynamic>> _sessions(String uid) => _user(uid).collection('sessions');

  static const _batchSize = 400; // Firestore allows 500 writes per batch.
  static const _pageSize = 300;

  @override
  Future<void> push(String uid, List<SyncRecord> records) async {
    for (var i = 0; i < records.length; i += _batchSize) {
      final batch = _db.batch();
      for (final r in records.skip(i).take(_batchSize)) {
        batch.set(_sessions(uid).doc(r.session.syncId), {
          ...SessionCodec.encode(r),
          'serverAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    }
  }

  Query<Map<String, dynamic>> _since(String uid, int sinceMs) => _sessions(uid)
      .where('serverAt', isGreaterThan: Timestamp.fromMillisecondsSinceEpoch(sinceMs))
      .orderBy('serverAt');

  static int? _serverAt(Map<String, dynamic> data) {
    final t = data['serverAt'];
    return t is Timestamp ? t.millisecondsSinceEpoch : null;
  }

  @override
  Future<List<RemoteChange>> pull(String uid, {required int sinceMs}) async {
    final out = <RemoteChange>[];
    var cursor = sinceMs;
    while (true) {
      final snap = await _since(uid, cursor).limit(_pageSize).get(const GetOptions(source: Source.server));
      for (final d in snap.docs) {
        final at = _serverAt(d.data());
        if (at == null) continue;
        final c = SessionCodec.decode(d.id, d.data(), serverAtMs: at);
        if (c != null) out.add(c);
        if (at > cursor) cursor = at;
      }
      if (snap.docs.length < _pageSize) break;
    }
    return out;
  }

  @override
  Stream<List<RemoteChange>> watch(String uid, {required int sinceMs}) =>
      _since(uid, sinceMs).snapshots().map((snap) {
        final out = <RemoteChange>[];
        for (final change in snap.docChanges) {
          if (change.type == DocumentChangeType.removed) continue;
          final data = change.doc.data();
          final at = data == null ? null : _serverAt(data);
          // Our own writes appear first without a server time; skip until set.
          if (data == null || at == null) continue;
          final c = SessionCodec.decode(change.doc.id, data, serverAtMs: at);
          if (c != null) out.add(c);
        }
        return out;
      });

  @override
  Future<RemotePrefs?> getPrefs(String uid) async {
    final doc = await _user(uid).get(const GetOptions(source: Source.server));
    final prefs = doc.data()?['prefs'];
    return prefs is Map ? RemotePrefs.fromMap(prefs.cast<String, dynamic>()) : null;
  }

  @override
  Future<void> putPrefs(String uid, RemotePrefs prefs) => _user(uid).set({
    'prefs': prefs.toMap(),
    'updatedAt': prefs.updatedAtMs,
  }, SetOptions(merge: true));

  @override
  Future<void> deleteAll(String uid) async {
    while (true) {
      final snap = await _sessions(uid).limit(_batchSize).get(const GetOptions(source: Source.server));
      if (snap.docs.isEmpty) break;
      final batch = _db.batch();
      for (final d in snap.docs) {
        batch.delete(d.reference);
      }
      await batch.commit();
    }
    await _user(uid).delete();
  }
}
