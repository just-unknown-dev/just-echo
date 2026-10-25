import 'package:just_storage/just_storage.dart';

/// Sync bookmarks kept on this device.
abstract class SyncMetaStore {
  /// The account this device last synced with.
  Future<String?> lastUid();
  Future<void> setLastUid(String? uid);

  /// Highest cloud `updatedAt` already pulled for [uid].
  Future<int> cursor(String uid);
  Future<void> setCursor(String uid, int ms);
}

class JustStorageSyncMetaStore implements SyncMetaStore {
  JustStorageSyncMetaStore(this._storage);

  static Future<JustStorageSyncMetaStore> open() async => JustStorageSyncMetaStore(await JustStorage.standard());

  final JustStandardStorage _storage;
  static const _uidKey = 'just_echo.sync.uid';
  static String _cursorKey(String uid) => 'just_echo.sync.cursor.$uid';

  @override
  Future<String?> lastUid() => _storage.read(_uidKey);

  @override
  Future<void> setLastUid(String? uid) => uid == null ? _storage.delete(_uidKey) : _storage.write(_uidKey, uid);

  @override
  Future<int> cursor(String uid) async => int.tryParse(await _storage.read(_cursorKey(uid)) ?? '') ?? 0;

  @override
  Future<void> setCursor(String uid, int ms) => _storage.write(_cursorKey(uid), '$ms');
}

class InMemorySyncMetaStore implements SyncMetaStore {
  String? _uid;
  final Map<String, int> _cursors = {};

  @override
  Future<String?> lastUid() async => _uid;

  @override
  Future<void> setLastUid(String? uid) async => _uid = uid;

  @override
  Future<int> cursor(String uid) async => _cursors[uid] ?? 0;

  @override
  Future<void> setCursor(String uid, int ms) async => _cursors[uid] = ms;
}
