import '../../data/models/content.dart';
import '../../data/models/session.dart';
import '../../data/models/settings.dart';
import '../../data/storage/session_repository.dart';

/// One session change coming down from the cloud.
class RemoteChange {
  const RemoteChange({
    required this.syncId,
    required this.updatedAtMs,
    required this.deleted,
    required this.serverAtMs,
    this.session,
  });

  final String syncId;

  /// Device time of the change; decides which version wins.
  final int updatedAtMs;
  final bool deleted;

  /// Server time the change reached the cloud; used as the pull cursor so
  /// devices with a wrong clock can't hide changes from each other.
  final int serverAtMs;

  /// Null for deletions.
  final PracticeSession? session;
}

/// Preferences that follow the user across devices.
class RemotePrefs {
  const RemotePrefs({
    required this.accent,
    required this.themeMode,
    required this.shadowAlong,
    required this.updatedAtMs,
  });

  factory RemotePrefs.from(AppSettings s) => RemotePrefs(
    accent: s.accent,
    themeMode: s.themeMode,
    shadowAlong: s.shadowAlong,
    updatedAtMs: s.prefsUpdatedAtMs,
  );

  final Accent accent;
  final AppThemeMode themeMode;
  final bool shadowAlong;
  final int updatedAtMs;

  AppSettings applyTo(AppSettings s) => s.copyWith(
    accent: accent,
    themeMode: themeMode,
    shadowAlong: shadowAlong,
    prefsUpdatedAtMs: updatedAtMs,
  );

  Map<String, dynamic> toMap() => {
    'accent': accent.name,
    'theme': themeMode.name,
    'shadowAlong': shadowAlong,
    'updatedAt': updatedAtMs,
  };

  static RemotePrefs? fromMap(Map<String, dynamic>? m) {
    if (m == null || m['updatedAt'] == null) return null;
    return RemotePrefs(
      accent: m['accent'] == 'uk' ? Accent.uk : Accent.us,
      themeMode: AppThemeMode.values.firstWhere((t) => t.name == m['theme'], orElse: () => AppThemeMode.system),
      shadowAlong: m['shadowAlong'] as bool? ?? false,
      updatedAtMs: (m['updatedAt'] as num).toInt(),
    );
  }
}

/// Cloud storage for one user's data. Audio never goes to the cloud.
abstract class RemoteStore {
  /// Writes sessions (and tombstones for deletions).
  Future<void> push(String uid, List<SyncRecord> records);

  /// Changes that reached the cloud after server time [sinceMs], oldest first.
  Future<List<RemoteChange>> pull(String uid, {required int sinceMs});

  /// Live changes after server time [sinceMs] while the app is open.
  Stream<List<RemoteChange>> watch(String uid, {required int sinceMs});

  Future<RemotePrefs?> getPrefs(String uid);
  Future<void> putPrefs(String uid, RemotePrefs prefs);

  /// Removes everything stored for [uid] (account deletion).
  Future<void> deleteAll(String uid);
}

/// Session <-> cloud document mapping, shared by implementations.
class SessionCodec {
  static const version = 1;

  static Map<String, dynamic> encode(SyncRecord r) {
    final s = r.session;
    if (r.deleted) {
      return {'syncId': s.syncId, 'updatedAt': s.updatedAt.millisecondsSinceEpoch, 'deleted': true, 'v': version};
    }
    return {
      'syncId': s.syncId,
      'mode': s.mode.name,
      'createdAt': s.createdAt.millisecondsSinceEpoch,
      'updatedAt': s.updatedAt.millisecondsSinceEpoch,
      'durationMs': s.durationMs,
      'title': s.title,
      'refId': s.refId,
      // Analysis, levels etc. as one string: small to index, under the 1 MB
      // document limit (a 3-minute journal is roughly 30 KB).
      'payload': s.encodePayload(),
      'deleted': false,
      'v': version,
    };
  }

  /// [serverAtMs] comes from the store (a server timestamp in Firestore).
  static RemoteChange? decode(String docId, Map<String, dynamic> m, {required int serverAtMs}) {
    final updatedAt = (m['updatedAt'] as num?)?.toInt();
    if (updatedAt == null || !isValidSyncId(docId)) return null;
    if (m['deleted'] == true) {
      return RemoteChange(syncId: docId, updatedAtMs: updatedAt, deleted: true, serverAtMs: serverAtMs);
    }
    try {
      final session = PracticeSession.fromColumns(
        id: null,
        syncId: docId,
        mode: m['mode'] as String,
        createdAtMs: (m['createdAt'] as num).toInt(),
        updatedAtMs: updatedAt,
        durationMs: (m['durationMs'] as num).toInt(),
        title: m['title'] as String,
        refId: m['refId'] as String?,
        payload: m['payload'] as String,
      );
      return RemoteChange(
        syncId: docId,
        updatedAtMs: updatedAt,
        deleted: false,
        serverAtMs: serverAtMs,
        session: session,
      );
    } catch (_) {
      return null; // A malformed document never breaks sync.
    }
  }
}
