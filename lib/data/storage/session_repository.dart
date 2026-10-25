import 'package:just_database/just_database.dart'
    show DbColumn, DbRecord, DbTable, JustDatabase;

import '../models/session.dart';

/// A local session plus its sync bookkeeping.
class SyncRecord {
  const SyncRecord(this.session, {required this.deleted});

  final PracticeSession session;

  /// A tombstone: deleted here, deletion not yet pushed to the cloud.
  final bool deleted;
}

/// Saves and loads practice sessions. The local store is always the source
/// of truth for the UI; cloud sync reads and writes through the sync methods.
abstract class SessionRepository {
  /// Visible sessions, newest first.
  Future<List<PracticeSession>> all();

  /// Saves a new or changed session. It counts as unsynced until pushed.
  Future<PracticeSession> save(PracticeSession session);

  /// Removes a session. If it was ever synced, a tombstone is kept until the
  /// deletion reaches the cloud; otherwise it is deleted outright.
  Future<void> delete(int id);

  /// Deletes everything on this device (no tombstones).
  Future<void> clear();

  // --- Sync support --------------------------------------------------------

  /// Sessions and tombstones changed since they were last synced.
  Future<List<SyncRecord>> pendingPush();

  /// Records that the version at [updatedAtMs] is in the cloud. Tombstones
  /// are purged once their deletion is synced.
  Future<void> markSynced(String syncId, int updatedAtMs);

  /// Applies a session from the cloud if it is newer than the local copy.
  /// Returns true if anything changed locally.
  Future<bool> applyRemote(PracticeSession session);

  /// Applies a deletion from the cloud. Returns true if a session was removed.
  Future<bool> applyRemoteDeletion(String syncId);

  /// Forgets all sync state (after sign-out or switching accounts): every
  /// session becomes unsynced local data and tombstones are dropped.
  Future<void> resetSyncState();
}

/// Sessions stored in a just_database table. Persists to a file on native
/// platforms and to OPFS / IndexedDB on web.
class JustDbSessionRepository implements SessionRepository {
  JustDbSessionRepository._(this._db);

  final JustDatabase _db;
  static final _table = _SessionTable();

  static Future<JustDbSessionRepository> open({bool persist = true, String name = 'just_echo'}) async =>
      attach(await JustDatabase.open(name, persist: persist));

  /// Uses an already-open database, creating or upgrading the table.
  static Future<JustDbSessionRepository> attach(JustDatabase db) async {
    await _table.createTable(db);
    await _migrate(db);
    return JustDbSessionRepository._(db);
  }

  /// v1 tables had no sync columns: add them and backfill.
  static Future<void> _migrate(JustDatabase db) async {
    // Sync getter: the async variant exists only on just_database's web class.
    final schema = db.getTableSchema(_SessionTable.name);
    final have = {for (final c in schema?.columns ?? const []) c.name.toLowerCase()};
    const added = {
      'sync_id': 'TEXT',
      'updated_at': 'INTEGER',
      'synced_at': 'INTEGER',
      'deleted': 'INTEGER DEFAULT 0',
    };
    var changed = false;
    for (final e in added.entries) {
      if (!have.contains(e.key)) {
        await _check(db.execute('ALTER TABLE ${_SessionTable.name} ADD COLUMN ${e.key} ${e.value}'));
        changed = true;
      }
    }
    if (!changed) return;
    final rows = await db.query('SELECT id, created_at FROM ${_SessionTable.name} WHERE sync_id IS NULL');
    for (final r in rows.rows) {
      final id = (r['id'] as num).toInt();
      final created = (r['created_at'] as num).toInt();
      await _check(db.execute(
        "UPDATE ${_SessionTable.name} SET sync_id = '${newSyncId()}', updated_at = $created, deleted = 0 WHERE id = $id",
      ));
    }
  }

  static Future<void> _check(Future<dynamic> result) async {
    final r = await result;
    if (r.success == false) throw StateError('Session table migration failed: ${r.errorMessage}');
  }

  static String _q(String syncId) {
    if (!isValidSyncId(syncId)) throw ArgumentError.value(syncId, 'syncId', 'invalid sync id');
    return "'$syncId'";
  }

  Future<_SessionRecord?> _bySyncId(String syncId) =>
      _table.findFirst(_db, where: 'sync_id = ${_q(syncId)}');

  @override
  Future<List<PracticeSession>> all() async {
    final rows = await _table.findAll(
      _db,
      where: 'deleted = 0 OR deleted IS NULL',
      orderBy: 'created_at',
      descending: true,
    );
    return [for (final r in rows) r.session];
  }

  @override
  Future<PracticeSession> save(PracticeSession session) async {
    if (session.id != null) {
      final existing = await _table.findById(_db, session.id!);
      await _table.update(_db, _SessionRecord(session, syncedAtMs: existing?.syncedAtMs));
      return session;
    }
    final saved = await _table.insert(_db, _SessionRecord(session));
    return session.copyWith(id: saved.id);
  }

  @override
  Future<void> delete(int id) async {
    final row = await _table.findById(_db, id);
    if (row == null) return;
    if (row.syncedAtMs == null) {
      await _table.deleteById(_db, id);
      return;
    }
    await _table.update(
      _db,
      _SessionRecord(
        row.session.copyWith(updatedAt: _nextStamp(row.session.updatedAt)),
        syncedAtMs: row.syncedAtMs,
        deleted: true,
      ),
    );
  }

  @override
  Future<void> clear() => _table.deleteAll(_db);

  @override
  Future<List<SyncRecord>> pendingPush() async {
    final rows = await _table.findAll(_db, where: 'synced_at IS NULL OR updated_at > synced_at');
    return [for (final r in rows) SyncRecord(r.session, deleted: r.deleted)];
  }

  @override
  Future<void> markSynced(String syncId, int updatedAtMs) async {
    final row = await _bySyncId(syncId);
    if (row == null) return;
    // A newer local change since the push stays pending.
    if (row.session.updatedAt.millisecondsSinceEpoch > updatedAtMs) return;
    if (row.deleted) {
      await _table.deleteById(_db, row.id!);
    } else {
      await _table.updateWhere(_db, {'synced_at': updatedAtMs}, 'sync_id = ${_q(syncId)}');
    }
  }

  @override
  Future<bool> applyRemote(PracticeSession remote) async {
    final row = await _bySyncId(remote.syncId);
    final remoteMs = remote.updatedAt.millisecondsSinceEpoch;
    if (row == null) {
      await _table.insert(_db, _SessionRecord(remote, syncedAtMs: remoteMs));
      return true;
    }
    final localMs = row.session.updatedAt.millisecondsSinceEpoch;
    if (remoteMs <= localMs) {
      // Same version (often our own write echoing back): just mark it synced.
      if (remoteMs == localMs && row.syncedAtMs != remoteMs) {
        await _table.updateWhere(_db, {'synced_at': remoteMs}, 'sync_id = ${_q(remote.syncId)}');
      }
      return false;
    }
    // Keep this device's audio; it never comes from the cloud.
    final merged = PracticeSession(
      id: row.id,
      syncId: remote.syncId,
      mode: remote.mode,
      createdAt: remote.createdAt,
      updatedAt: remote.updatedAt,
      durationMs: remote.durationMs,
      title: remote.title,
      accent: remote.accent,
      category: remote.category,
      refId: remote.refId,
      audioRef: row.session.audioRef,
      promptText: remote.promptText,
      levels: remote.levels,
      levelIntervalMs: remote.levelIntervalMs,
      analysis: remote.analysis,
    );
    await _table.update(_db, _SessionRecord(merged, syncedAtMs: remoteMs));
    return true;
  }

  @override
  Future<bool> applyRemoteDeletion(String syncId) async {
    final row = await _bySyncId(syncId);
    if (row == null) return false;
    await _table.deleteById(_db, row.id!);
    return !row.deleted;
  }

  @override
  Future<void> resetSyncState() async {
    await _table.deleteWhere(_db, 'deleted = 1');
    await _table.updateWhere(_db, {'synced_at': null}, 'synced_at IS NOT NULL');
  }
}

/// A change time that is always later than [previous], even if this
/// device's clock is behind the one that last changed the session.
DateTime _nextStamp(DateTime previous) {
  final now = DateTime.now();
  return now.isAfter(previous) ? now : previous.add(const Duration(milliseconds: 1));
}

class _SessionRecord extends DbRecord {
  _SessionRecord(this.session, {this.syncedAtMs, this.deleted = false}) : super(id: session.id);

  final PracticeSession session;
  final int? syncedAtMs;
  final bool deleted;

  @override
  Map<String, dynamic> toMap() => {
    'mode': session.mode.name,
    'created_at': session.createdAt.millisecondsSinceEpoch,
    'duration_ms': session.durationMs,
    'title': session.title,
    'ref_id': session.refId,
    'audio_ref': session.audioRef,
    'payload': session.encodePayload(),
    'sync_id': session.syncId,
    'updated_at': session.updatedAt.millisecondsSinceEpoch,
    'synced_at': syncedAtMs,
    'deleted': deleted ? 1 : 0,
  };
}

class _SessionTable extends DbTable<_SessionRecord> {
  static const name = 'sessions';

  @override
  String get tableName => name;

  @override
  List<DbColumn> get columns => [
    DbColumn.text('mode', notNull: true),
    DbColumn.integer('created_at', notNull: true),
    DbColumn.integer('duration_ms', notNull: true),
    DbColumn.text('title', notNull: true),
    DbColumn.text('ref_id'),
    DbColumn.text('audio_ref'),
    DbColumn.text('payload', notNull: true),
    DbColumn.text('sync_id'),
    DbColumn.integer('updated_at'),
    DbColumn.integer('synced_at'),
    DbColumn.integer('deleted', defaultValue: 0),
  ];

  @override
  _SessionRecord fromRow(Map<String, dynamic> row) => _SessionRecord(
    PracticeSession.fromColumns(
      id: row['id'] as int?,
      syncId: row['sync_id'] as String?,
      mode: row['mode'] as String,
      createdAtMs: (row['created_at'] as num).toInt(),
      updatedAtMs: (row['updated_at'] as num?)?.toInt(),
      durationMs: (row['duration_ms'] as num).toInt(),
      title: row['title'] as String,
      refId: row['ref_id'] as String?,
      audioRef: row['audio_ref'] as String?,
      payload: row['payload'] as String,
    ),
    syncedAtMs: (row['synced_at'] as num?)?.toInt(),
    deleted: ((row['deleted'] as num?) ?? 0) != 0,
  );
}

/// Keeps sessions in memory. Used by tests and when storage is unavailable.
class InMemorySessionRepository implements SessionRepository {
  final Map<String, _MemRow> _rows = {};
  int _nextId = 1;

  @override
  Future<List<PracticeSession>> all() async =>
      [for (final r in _rows.values) if (!r.deleted) r.session]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<PracticeSession> save(PracticeSession session) async {
    final existing = _rows[session.syncId];
    final saved = session.id == null ? session.copyWith(id: existing?.session.id ?? _nextId++) : session;
    _rows[saved.syncId] = _MemRow(saved, syncedAtMs: existing?.syncedAtMs);
    return saved;
  }

  @override
  Future<void> delete(int id) async {
    final row = _rows.values.where((r) => r.session.id == id).firstOrNull;
    if (row == null) return;
    if (row.syncedAtMs == null) {
      _rows.remove(row.session.syncId);
    } else {
      _rows[row.session.syncId] = _MemRow(
        row.session.copyWith(updatedAt: _nextStamp(row.session.updatedAt)),
        syncedAtMs: row.syncedAtMs,
        deleted: true,
      );
    }
  }

  @override
  Future<void> clear() async => _rows.clear();

  @override
  Future<List<SyncRecord>> pendingPush() async => [
    for (final r in _rows.values)
      if (r.syncedAtMs == null || r.session.updatedAt.millisecondsSinceEpoch > r.syncedAtMs!)
        SyncRecord(r.session, deleted: r.deleted),
  ];

  @override
  Future<void> markSynced(String syncId, int updatedAtMs) async {
    final r = _rows[syncId];
    if (r == null || r.session.updatedAt.millisecondsSinceEpoch > updatedAtMs) return;
    if (r.deleted) {
      _rows.remove(syncId);
    } else {
      _rows[syncId] = _MemRow(r.session, syncedAtMs: updatedAtMs);
    }
  }

  @override
  Future<bool> applyRemote(PracticeSession remote) async {
    final r = _rows[remote.syncId];
    final remoteMs = remote.updatedAt.millisecondsSinceEpoch;
    if (r == null) {
      _rows[remote.syncId] = _MemRow(remote.copyWith(id: _nextId++), syncedAtMs: remoteMs);
      return true;
    }
    final localMs = r.session.updatedAt.millisecondsSinceEpoch;
    if (remoteMs <= localMs) {
      if (remoteMs == localMs) _rows[remote.syncId] = _MemRow(r.session, syncedAtMs: remoteMs, deleted: r.deleted);
      return false;
    }
    _rows[remote.syncId] = _MemRow(
      remote.copyWith(id: r.session.id, audioRef: r.session.audioRef),
      syncedAtMs: remoteMs,
    );
    return true;
  }

  @override
  Future<bool> applyRemoteDeletion(String syncId) async {
    final r = _rows.remove(syncId);
    return r != null && !r.deleted;
  }

  @override
  Future<void> resetSyncState() async {
    _rows.removeWhere((_, r) => r.deleted);
    _rows.updateAll((_, r) => _MemRow(r.session));
  }
}

class _MemRow {
  _MemRow(this.session, {this.syncedAtMs, this.deleted = false});
  final PracticeSession session;
  final int? syncedAtMs;
  final bool deleted;
}
