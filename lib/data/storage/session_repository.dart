import 'package:just_database/just_database.dart'
    show DbColumn, DbRecord, DbTable, JustDatabase;

import '../models/session.dart';

/// Saves and loads practice sessions.
abstract class SessionRepository {
  /// All sessions, newest first.
  Future<List<PracticeSession>> all();
  Future<PracticeSession> save(PracticeSession session);
  Future<void> delete(int id);
  Future<void> clear();
}

/// Sessions stored in a just_database table. Persists to a file on native
/// platforms and to OPFS / IndexedDB on web.
class JustDbSessionRepository implements SessionRepository {
  JustDbSessionRepository._(this._db);

  final JustDatabase _db;
  static final _table = _SessionTable();

  static Future<JustDbSessionRepository> open({bool persist = true}) async {
    final db = await JustDatabase.open('just_echo', persist: persist);
    await _table.createTable(db);
    return JustDbSessionRepository._(db);
  }

  @override
  Future<List<PracticeSession>> all() async {
    final rows = await _table.findAll(
      _db,
      orderBy: 'created_at',
      descending: true,
    );
    return [for (final r in rows) r.session];
  }

  @override
  Future<PracticeSession> save(PracticeSession session) async {
    final record = _SessionRecord(session);
    if (session.id != null) {
      await _table.update(_db, record);
      return session;
    }
    final saved = await _table.insert(_db, record);
    return session.copyWith(id: saved.id);
  }

  @override
  Future<void> delete(int id) => _table.deleteById(_db, id);

  @override
  Future<void> clear() => _table.deleteAll(_db);
}

class _SessionRecord extends DbRecord {
  _SessionRecord(this.session) : super(id: session.id);

  final PracticeSession session;

  @override
  Map<String, dynamic> toMap() => {
    'mode': session.mode.name,
    'created_at': session.createdAt.millisecondsSinceEpoch,
    'duration_ms': session.durationMs,
    'title': session.title,
    'ref_id': session.refId,
    'audio_ref': session.audioRef,
    'payload': session.encodePayload(),
  };
}

class _SessionTable extends DbTable<_SessionRecord> {
  @override
  String get tableName => 'sessions';

  @override
  List<DbColumn> get columns => [
    DbColumn.text('mode', notNull: true),
    DbColumn.integer('created_at', notNull: true),
    DbColumn.integer('duration_ms', notNull: true),
    DbColumn.text('title', notNull: true),
    DbColumn.text('ref_id'),
    DbColumn.text('audio_ref'),
    DbColumn.text('payload', notNull: true),
  ];

  @override
  _SessionRecord fromRow(Map<String, dynamic> row) => _SessionRecord(
    PracticeSession.fromColumns(
      id: row['id'] as int?,
      mode: row['mode'] as String,
      createdAtMs: (row['created_at'] as num).toInt(),
      durationMs: (row['duration_ms'] as num).toInt(),
      title: row['title'] as String,
      refId: row['ref_id'] as String?,
      audioRef: row['audio_ref'] as String?,
      payload: row['payload'] as String,
    ),
  );
}

/// Keeps sessions in memory. Used by tests.
class InMemorySessionRepository implements SessionRepository {
  final List<PracticeSession> _items = [];
  int _nextId = 1;

  @override
  Future<List<PracticeSession>> all() async =>
      [..._items]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<PracticeSession> save(PracticeSession session) async {
    if (session.id != null) {
      final i = _items.indexWhere((s) => s.id == session.id);
      if (i >= 0) _items[i] = session;
      return session;
    }
    final saved = session.copyWith(id: _nextId++);
    _items.add(saved);
    return saved;
  }

  @override
  Future<void> delete(int id) async => _items.removeWhere((s) => s.id == id);

  @override
  Future<void> clear() async => _items.clear();
}
