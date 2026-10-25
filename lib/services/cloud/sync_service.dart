import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import '../../data/models/settings.dart';
import '../../data/storage/session_repository.dart';
import 'remote_store.dart';
import 'sync_meta_store.dart';

enum SyncPhase { off, syncing, idle, offline, error }

/// Offline-first sync between the local database and the cloud.
///
/// The local database is always the source of truth for the UI. When a user
/// is signed in, local changes are pushed (debounced), cloud changes are
/// pulled by server time and applied with last-write-wins, and a live
/// listener keeps other devices' changes flowing in while the app is open.
/// Everything is idempotent, so a failed or interrupted sync simply runs
/// again later.
class SyncService {
  SyncService({
    required this.repo,
    required this.remote,
    required this.meta,
    required this.onSessionsChanged,
    required this.readSettings,
    required this.applyRemotePrefs,
    this.timeout = const Duration(seconds: 30),
    this.debounce = const Duration(milliseconds: 1500),
  });

  final SessionRepository repo;
  final RemoteStore remote;
  final SyncMetaStore meta;

  /// Called after cloud changes altered local sessions.
  final Future<void> Function() onSessionsChanged;
  final AppSettings Function() readSettings;
  final Future<void> Function(RemotePrefs prefs) applyRemotePrefs;
  final Duration timeout;
  final Duration debounce;

  final phase = Signal(SyncPhase.off);
  final lastSyncedAt = Signal<DateTime?>(null);
  final lastError = Signal<String?>(null);

  String? _uid;
  StreamSubscription<List<RemoteChange>>? _watch;
  Timer? _timer;
  Future<void> _queue = Future<void>.value();

  bool get active => _uid != null;
  String? get uid => _uid;

  String? _startingUid;
  Future<void>? _starting;

  /// Starts syncing for [uid]. The first time this device syncs with an
  /// account, all local practice is uploaded into it. Calls made while a
  /// start for the same account is in flight wait for that start.
  Future<void> start(String uid) {
    if (_uid == uid) return Future<void>.value();
    if (_startingUid == uid && _starting != null) return _starting!;
    _startingUid = uid;
    return _starting = _start(uid).whenComplete(() {
      if (_startingUid == uid) {
        _startingUid = null;
        _starting = null;
      }
    });
  }

  Future<void> _start(String uid) async {
    await _stopWatch();
    await _serial(() async {
      if (await meta.lastUid() != uid) {
        await repo.resetSyncState();
        await meta.setCursor(uid, 0);
        await meta.setLastUid(uid);
      }
    });
    _uid = uid;
    await syncNow();
    if (_uid == uid) await _startWatch(uid);
  }

  /// Stops syncing (sign-out). Local data stays; it will upload again into
  /// whichever account signs in next.
  Future<void> stop() async {
    _timer?.cancel();
    await _stopWatch();
    if (_uid == null && phase.value == SyncPhase.off) return;
    _uid = null;
    await _serial(() async {
      await repo.resetSyncState();
      await meta.setLastUid(null);
    });
    phase.value = SyncPhase.off;
    lastError.value = null;
  }

  /// Syncs soon (after local changes). Rapid changes collapse into one sync.
  void schedule() {
    if (!active) return;
    _timer?.cancel();
    _timer = Timer(debounce, () => unawaited(syncNow()));
  }

  /// Pushes, pulls and syncs preferences now.
  Future<void> syncNow() => _serial(() async {
    final uid = _uid;
    if (uid == null) return;
    phase.value = SyncPhase.syncing;
    try {
      await _push(uid);
      await _pull(uid);
      await _syncPrefs(uid);
      if (_uid != uid) return;
      lastSyncedAt.value = DateTime.now();
      lastError.value = null;
      phase.value = SyncPhase.idle;
    } catch (e) {
      if (_uid != uid) return;
      final offline = _isOffline(e);
      debugPrint('Sync ${offline ? 'offline' : 'failed'}: $e');
      lastError.value = offline ? null : _describe(e);
      phase.value = offline ? SyncPhase.offline : SyncPhase.error;
    }
  });

  Future<void> dispose() async {
    _timer?.cancel();
    await _stopWatch();
  }

  // ---------------------------------------------------------------------------

  Future<void> _push(String uid) async {
    final pending = await repo.pendingPush();
    if (pending.isEmpty) return;
    await remote.push(uid, pending).timeout(timeout);
    for (final r in pending) {
      await repo.markSynced(r.session.syncId, r.session.updatedAt.millisecondsSinceEpoch);
    }
  }

  Future<void> _pull(String uid) async {
    final since = await meta.cursor(uid);
    final changes = await remote.pull(uid, sinceMs: since).timeout(timeout);
    await _apply(uid, changes);
  }

  Future<void> _apply(String uid, List<RemoteChange> changes) async {
    if (changes.isEmpty) return;
    var changed = false;
    var cursor = await meta.cursor(uid);
    for (final c in changes) {
      changed |= c.deleted ? await repo.applyRemoteDeletion(c.syncId) : await repo.applyRemote(c.session!);
      cursor = max(cursor, c.serverAtMs);
    }
    await meta.setCursor(uid, cursor);
    if (changed) await onSessionsChanged();
  }

  Future<void> _syncPrefs(String uid) async {
    final local = readSettings();
    final cloud = await remote.getPrefs(uid).timeout(timeout);
    if (cloud == null || local.prefsUpdatedAtMs > cloud.updatedAtMs) {
      await remote.putPrefs(uid, RemotePrefs.from(local)).timeout(timeout);
    } else if (cloud.updatedAtMs > local.prefsUpdatedAtMs) {
      await applyRemotePrefs(cloud);
    }
  }

  Future<void> _startWatch(String uid) async {
    final since = await meta.cursor(uid);
    _watch = remote.watch(uid, sinceMs: since).listen(
      (changes) {
        if (_uid != uid || changes.isEmpty) return;
        unawaited(_serial(() => _apply(uid, changes)));
      },
      onError: (Object e) => debugPrint('Sync listener: $e'),
    );
  }

  Future<void> _stopWatch() async {
    await _watch?.cancel();
    _watch = null;
  }

  /// Runs [job] after any job already queued, so the local database is never
  /// touched by two sync steps at once.
  Future<void> _serial(Future<void> Function() job) {
    final next = _queue.then((_) => job());
    _queue = next.catchError((Object _) {});
    return next;
  }

  static bool _isOffline(Object e) {
    if (e is TimeoutException) return true;
    final s = e.toString().toLowerCase();
    return s.contains('unavailable') || s.contains('network') || s.contains('offline') || s.contains('failed host lookup');
  }

  static String _describe(Object e) {
    final s = e.toString();
    if (s.contains('permission-denied')) return 'The cloud refused access. Try signing out and in again.';
    if (s.contains('resource-exhausted')) return 'The cloud is busy. Sync will try again later.';
    return 'Sync hit a problem. It will try again.';
  }
}
