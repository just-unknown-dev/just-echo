import 'package:flutter_test/flutter_test.dart';
import 'package:just_database/just_database.dart' show JustDatabase;
import 'package:just_echo/app/app_state.dart';
import 'package:just_echo/data/models/content.dart';
import 'package:just_echo/data/models/session.dart';
import 'package:just_echo/data/models/settings.dart';
import 'package:just_echo/data/storage/session_repository.dart';
import 'package:just_echo/data/storage/settings_repository.dart';
import 'package:just_echo/services/analysis/preview_transcriber.dart';
import 'package:just_echo/services/analysis/speech_analyzer.dart';
import 'package:just_echo/services/audio/audio_store.dart';
import 'package:just_echo/services/audio/recording_controller.dart';
import 'package:just_echo/services/cloud/sync_meta_store.dart';
import 'package:just_echo/services/cloud/sync_service.dart';
import 'package:just_echo/services/coach/rule_based_coach.dart';
import 'package:just_echo/services/reminders/reminder_service.dart';

import 'helpers.dart';
import 'support/cloud_fakes.dart';

/// One device: its own local database and sync engine, sharing a cloud.
class Device {
  Device(this.remote, this.repo);

  final InMemoryRemoteStore remote;
  final SessionRepository repo;
  AppSettings settings = const AppSettings();
  int reloads = 0;

  late final SyncService sync = SyncService(
    repo: repo,
    remote: remote,
    meta: InMemorySyncMetaStore(),
    onSessionsChanged: () async => reloads++,
    readSettings: () => settings,
    applyRemotePrefs: (p) async => settings = p.applyTo(settings),
    debounce: Duration.zero,
  );

  Future<List<PracticeSession>> sessions() => repo.all();
}

int _dbCounter = 0;
Future<SessionRepository> justDbRepo() async =>
    JustDbSessionRepository.open(persist: false, name: 'sync_test_${_dbCounter++}');

PracticeSession sample(String title, {DateTime? at}) => PracticeSession(
  mode: PracticeMode.journal,
  createdAt: at ?? DateTime(2026, 10, 25, 9),
  durationMs: 60000,
  title: title,
  accent: Accent.us,
  levels: const [0.1, 0.6, 0.3],
);

void main() {
  late InMemoryRemoteStore cloud;
  setUp(() => cloud = InMemoryRemoteStore());

  test('first sign-in uploads practice that was recorded offline', () async {
    final a = Device(cloud, await justDbRepo());
    await a.repo.save(sample('Morning journal'));
    await a.repo.save(sample('Pacing drill'));

    await a.sync.start('u1');

    expect(cloud.docsFor('u1').length, 2);
    expect(await a.repo.pendingPush(), isEmpty);
    expect(a.sync.phase.value, SyncPhase.idle);
  });

  test('a second device pulls the history', () async {
    final a = Device(cloud, await justDbRepo());
    final saved = await a.repo.save(sample('Morning journal'));
    await a.sync.start('u1');

    final b = Device(cloud, InMemorySessionRepository());
    await b.sync.start('u1');

    final onB = await b.sessions();
    expect(onB.map((s) => s.syncId), [saved.syncId]);
    expect(onB.single.title, 'Morning journal');
    expect(onB.single.levels.length, 3);
    expect(onB.single.audioRef, isNull); // audio never leaves the device
    expect(b.reloads, 1);
  });

  test('deletions travel between devices', () async {
    final a = Device(cloud, await justDbRepo());
    await a.repo.save(sample('Keep me'));
    await a.repo.save(sample('Delete me'));
    await a.sync.start('u1');

    final b = Device(cloud, await justDbRepo());
    await b.sync.start('u1');
    final victim = (await b.sessions()).firstWhere((s) => s.title == 'Delete me');
    await b.repo.delete(victim.id!);
    expect((await b.sessions()).length, 1);
    await b.sync.syncNow();
    expect(cloud.docsFor('u1')[victim.syncId]!.data['deleted'], isTrue);
    expect(await b.repo.pendingPush(), isEmpty, reason: 'tombstone purged after sync');

    await a.sync.syncNow();
    expect((await a.sessions()).map((s) => s.title), ['Keep me']);
  });

  test('changes from another device arrive live while the app is open', () async {
    final a = Device(cloud, InMemorySessionRepository());
    final b = Device(cloud, InMemorySessionRepository());
    await a.sync.start('u1');
    await b.sync.start('u1');

    await a.repo.save(sample('Fresh take'));
    await a.sync.syncNow();
    await pumpEventQueue();

    expect((await b.sessions()).map((s) => s.title), ['Fresh take']);
  });

  test('offline: practice is kept and syncs when the connection returns', () async {
    final a = Device(cloud, await justDbRepo());
    await a.sync.start('u1');

    cloud.offline = true;
    await a.repo.save(sample('Recorded on a plane'));
    await a.sync.syncNow();
    expect(a.sync.phase.value, SyncPhase.offline);
    expect((await a.repo.pendingPush()).length, 1);
    expect((await a.sessions()).length, 1);

    cloud.offline = false;
    await a.sync.syncNow();
    expect(a.sync.phase.value, SyncPhase.idle);
    expect(cloud.docsFor('u1').length, 1);
  });

  test('signing out then into another account uploads into that account', () async {
    final a = Device(cloud, await justDbRepo());
    await a.repo.save(sample('Mine'));
    await a.sync.start('u1');
    await a.sync.stop();
    expect(a.sync.phase.value, SyncPhase.off);
    expect((await a.sessions()).length, 1, reason: 'local data stays after sign-out');

    await a.sync.start('u2');
    expect(cloud.docsFor('u2').length, 1);
    expect(cloud.docsFor('u1').length, 1);
  });

  test('preferences follow the most recent change', () async {
    final a = Device(cloud, InMemorySessionRepository())
      ..settings = const AppSettings(accent: Accent.uk, themeMode: AppThemeMode.dark, prefsUpdatedAtMs: 5000);
    await a.sync.start('u1');

    final b = Device(cloud, InMemorySessionRepository());
    await b.sync.start('u1');
    expect(b.settings.accent, Accent.uk);
    expect(b.settings.themeMode, AppThemeMode.dark);
    expect(b.settings.onboardingDone, isFalse, reason: 'per-device settings never sync');
  });

  test('a device with a slow clock still gets its changes through', () async {
    final a = Device(cloud, InMemorySessionRepository());
    await a.repo.save(sample('Now'));
    await a.sync.start('u1');

    // Device B thinks it is 2020.
    final b = Device(cloud, InMemorySessionRepository());
    await b.sync.start('u1');
    await b.repo.save(sample('From the past', at: DateTime(2020, 1, 1)));
    await b.sync.syncNow();

    await a.sync.syncNow();
    expect((await a.sessions()).map((s) => s.title), containsAll(['Now', 'From the past']));
  });

  test('deleting a never-synced session leaves no tombstone', () async {
    final repo = await justDbRepo();
    final s = await repo.save(sample('Scratch'));
    await repo.delete(s.id!);
    expect(await repo.all(), isEmpty);
    expect(await repo.pendingPush(), isEmpty);
  });

  test('v1 databases gain sync columns on upgrade', () async {
    final db = await JustDatabase.open('migration_${_dbCounter++}', persist: false);
    await db.execute(
      'CREATE TABLE sessions (id INTEGER PRIMARY KEY AUTOINCREMENT, mode TEXT NOT NULL, '
      'created_at INTEGER NOT NULL, duration_ms INTEGER NOT NULL, title TEXT NOT NULL, '
      'ref_id TEXT, audio_ref TEXT, payload TEXT NOT NULL)',
    );
    final payload = sample('x').encodePayload().replaceAll("'", "''");
    await db.execute(
      "INSERT INTO sessions (mode, created_at, duration_ms, title, payload) "
      "VALUES ('journal', 1761379200000, 60000, 'Old session', '$payload')",
    );

    final repo = await JustDbSessionRepository.attach(db);
    final all = await repo.all();
    expect(all.single.title, 'Old session');
    expect(isValidSyncId(all.single.syncId), isTrue);
    expect(all.single.updatedAt, all.single.createdAt);
    expect((await repo.pendingPush()).length, 1);
  });

  test('app state: cloud connects after startup without blocking it', () async {
    final state = AppState(
      sessionRepo: InMemorySessionRepository(),
      settingsRepo: InMemorySettingsRepository(const AppSettings(onboardingDone: true)),
      audioStore: AudioStore(),
      analyzer: SpeechAnalyzer(transcriber: const PreviewTranscriber(), coach: const RuleBasedCoach()),
      reminders: ReminderService(),
    )..cloudStarting();
    await state.load();
    expect(state.cloudStatus.value, CloudStatus.starting);
    expect(state.cloudAvailable, isFalse);
    await state.sessionRepo.save(sample('Recorded before the cloud connected'));

    final auth = FakeCloudAuth();
    await state.attachCloud(auth: auth, remote: cloud, meta: InMemorySyncMetaStore());
    expect(state.cloudStatus.value, CloudStatus.ready);
    expect(state.cloudAvailable, isTrue);

    expect(await auth.createAccount('late@example.com', 'secret1'), isNull);
    expect(state.user.value?.email, 'late@example.com', reason: 'stable user signal follows the new auth');
    // Sign-in already began syncing; this waits for that same start.
    await state.sync!.start('uid-late@example.com');
    expect(cloud.docsFor('uid-late@example.com').length, 1);
  });

  test('app state: cloud that fails to start leaves the app offline', () async {
    final state = AppState(
      sessionRepo: InMemorySessionRepository(),
      settingsRepo: InMemorySettingsRepository(),
      audioStore: AudioStore(),
      analyzer: SpeechAnalyzer(transcriber: const PreviewTranscriber(), coach: const RuleBasedCoach()),
      reminders: ReminderService(),
    )..cloudStarting();
    await state.load();
    state.cloudUnavailable();
    expect(state.cloudStatus.value, CloudStatus.unavailable);
    expect(state.sync, isNull);
  });

  test('app state: create account, sync a take, delete account', () async {
    final auth = FakeCloudAuth();
    final state = AppState(
      sessionRepo: InMemorySessionRepository(),
      settingsRepo: InMemorySettingsRepository(const AppSettings(onboardingDone: true)),
      audioStore: AudioStore(),
      analyzer: SpeechAnalyzer(transcriber: const PreviewTranscriber(), coach: const RuleBasedCoach()),
      reminders: ReminderService(),
      auth: auth,
      remote: cloud,
      syncMeta: InMemorySyncMetaStore(),
    );
    await state.load();
    expect(state.cloudAvailable, isTrue);

    await state.completeTake(
      mode: PracticeMode.journal,
      take: RecordingResult(
        key: 'rec_1',
        audioRef: null,
        durationMs: 12000,
        levels: envelope([(0.5, false), (5, true), (1, false), (5, true)]),
        levelIntervalMs: 100,
      ),
      title: 'Offline take',
    );

    expect(await auth.createAccount('me@example.com', 'secret1'), isNull);
    await state.sync!.start('uid-me@example.com'); // already started by the listener; idempotent
    await state.sync!.syncNow();
    expect(cloud.docsFor('uid-me@example.com').length, 1);

    expect(await state.deleteAccount(), isNull);
    expect(cloud.docsFor('uid-me@example.com'), isEmpty);
    expect(auth.user.value, isNull);
    expect(state.sessions.value.length, 1, reason: 'local practice survives account deletion');
  });
}
