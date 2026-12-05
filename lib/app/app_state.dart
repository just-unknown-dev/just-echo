import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import '../data/models/content.dart';
import '../data/models/session.dart';
import '../data/models/settings.dart';
import '../data/storage/session_repository.dart';
import '../data/storage/settings_repository.dart';
import '../services/analysis/asr/speech_model_manager.dart';
import '../services/analysis/speech_analyzer.dart';
import '../services/analysis/text_utils.dart';
import '../services/audio/audio_store.dart';
import '../services/audio/recording_controller.dart';
import '../services/audio/voices/voice_catalog.dart';
import '../services/audio/voices/voice_library.dart';
import '../services/cloud/cloud_auth.dart';
import '../services/cloud/remote_store.dart';
import '../services/cloud/sync_meta_store.dart';
import '../services/cloud/sync_service.dart';
import '../services/coach/smart/smart_tips_prompt.dart';
import '../services/coach/smart/smart_tips_service.dart';
import '../services/habits/habits.dart';
import '../services/reminders/reminder_service.dart';

/// Whether optional cloud features are usable yet.
enum CloudStatus {
  /// Firebase is still starting in the background.
  starting,
  ready,

  /// Not supported here (Linux) or Firebase couldn't start.
  unavailable,
}

/// App-wide state as signals: settings, session history and what's derived
/// from them (streak, today's plan), plus optional cloud sign-in and sync.
///
/// Offline first: everything works without an account. Signing in only adds
/// backup and sync on top of the local database, and the cloud connects in
/// the background after the app is already on screen ([attachCloud]).
class AppState {
  AppState({
    required this.sessionRepo,
    required this.settingsRepo,
    required this.audioStore,
    required this.analyzer,
    required this.reminders,
    this.speechModel,
    this.smartTips,
    VoiceLibrary? voices,
    CloudAuth? auth,
    RemoteStore? remote,
    SyncMetaStore? syncMeta,
    DateTime Function()? clock,
  }) : _auth = auth ?? OfflineCloudAuth(),
       _clock = clock ?? DateTime.now,
       voices = voices ?? VoiceLibrary(packs: const [], tts: null, readDeviceVoices: () async => const []) {
    if (remote != null && _auth.available) {
      sync = _newSync(remote, syncMeta ?? InMemorySyncMetaStore());
      cloudStatus.value = CloudStatus.ready;
    }
  }

  final SessionRepository sessionRepo;
  final SettingsRepository settingsRepo;
  final AudioStore audioStore;
  final SpeechAnalyzer analyzer;
  final ReminderService reminders;

  /// The optional on-device speech model, or null where it can't run.
  final SpeechModelManager? speechModel;

  /// Optional smart tips from an on-device language model, or null where
  /// they can't run (the web).
  final SmartTipsService? smartTips;

  /// Whether new free-speech takes get smart tips: turned on, and the model
  /// is on this device.
  bool get smartTipsOn => settings.value.smartTips && (smartTips?.installed ?? false);

  /// The voices the reference reading can use, and the downloadable packs.
  final VoiceLibrary voices;

  /// The voice chosen for [accent] on this device.
  VoiceChoice voiceFor(Accent accent) => voices.resolve(accent, settings.value.voiceFor(accent));

  /// Reads [accent] in the voice saved as [id] from now on; null for
  /// automatic.
  Future<void> setVoice(Accent accent, String? id) => updateSettings((s) => s.withVoice(accent, id));

  /// Deletes a downloaded voice pack. Accents that used one of its voices go
  /// back to automatic.
  Future<void> removeVoicePack(ModelManager<VoicePack> pack) async {
    final prefix = '${pack.spec.key}/';
    final s = settings.value;
    final using = [
      for (final e in s.voices.entries)
        if (e.value.startsWith(prefix)) e.key,
    ];
    if (using.isNotEmpty) {
      await updateSettings((x) => x.copyWith(voices: {
        for (final e in x.voices.entries)
          if (!e.value.startsWith(prefix)) e.key: e.value,
      }));
    }
    await voices.release();
    await pack.remove();
  }

  /// Sign-in. Offline until [attachCloud] swaps in the real one.
  CloudAuth get auth => _auth;
  CloudAuth _auth;

  /// Null until the cloud is connected (or when it isn't available).
  SyncService? sync;
  final DateTime Function() _clock;

  final cloudStatus = Signal(CloudStatus.unavailable);

  /// The signed-in user. Stable across [attachCloud], so the UI can listen
  /// to it before the cloud has connected.
  final user = Signal<CloudUser?>(null);

  bool get cloudAvailable => cloudStatus.value == CloudStatus.ready && auth.available && sync != null;

  SyncService _newSync(RemoteStore remote, SyncMetaStore meta) => SyncService(
    repo: sessionRepo,
    remote: remote,
    meta: meta,
    onSessionsChanged: reloadSessions,
    readSettings: () => settings.value,
    applyRemotePrefs: _applyRemotePrefs,
  );

  final settings = Signal(const AppSettings());
  final sessions = Signal<List<PracticeSession>>(const []);
  final loaded = Signal(false);

  /// Today's date; bumped when the app resumes so the plan rolls over.
  late final today = Signal(dayOf(_clock()));

  late final streak = Computed(
    () => StreakInfo.compute(sessions.value.map((s) => s.createdAt), today.value),
  );

  late final plan = Computed(() => DailyPlan.build(today.value, sessions.value));

  DateTime now() => _clock();

  /// Loads what the first screen needs: settings and local history. Slower
  /// work (reminders, cloud) happens in the background.
  Future<void> load() async {
    settings.value = await settingsRepo.load();
    await reloadSessions();
    loaded.value = true;
    // Windows reminders are scheduled a week at a time; top them up.
    final s = settings.value;
    if (s.remindersEnabled && reminders.supported) {
      unawaited(reminders.schedule(s.reminderHour, s.reminderMinute).catchError((Object e) {
        debugPrint('Reminder top-up failed: $e');
        return false;
      }));
    }
    if (cloudAvailable) await _startAuth();
  }

  /// The cloud is about to connect in the background.
  void cloudStarting() {
    if (cloudStatus.value != CloudStatus.ready) cloudStatus.value = CloudStatus.starting;
  }

  /// The cloud couldn't start; the app stays fully offline.
  void cloudUnavailable() {
    if (cloudStatus.value != CloudStatus.ready) cloudStatus.value = CloudStatus.unavailable;
  }

  /// Connects sign-in and sync once Firebase has started.
  Future<void> attachCloud({required CloudAuth auth, required RemoteStore remote, required SyncMetaStore meta}) async {
    if (cloudStatus.value == CloudStatus.ready || !auth.available) return;
    _auth = auth;
    sync = _newSync(remote, meta);
    cloudStatus.value = CloudStatus.ready;
    await _startAuth();
  }

  Future<void> _startAuth() async {
    auth.user.addListener(_onAuthChanged);
    await auth.start();
    _onAuthChanged();
  }

  /// Re-reads sessions from the local database (e.g. after a sync pull).
  Future<void> reloadSessions() async {
    try {
      sessions.value = await sessionRepo.all();
    } catch (e) {
      debugPrint('Could not load sessions: $e');
    }
  }

  void _onAuthChanged() {
    final current = auth.user.value;
    user.value = current;
    final s = sync;
    if (s == null) return;
    if (current != null) {
      unawaited(s.start(current.uid));
    } else if (s.active) {
      unawaited(s.stop());
    }
  }

  /// When the app comes back to the foreground.
  void onResume() {
    refreshDay();
    if (sync?.active ?? false) unawaited(sync!.syncNow());
    smartTips?.resume();
  }

  /// When a phone app goes to the background: frees the models in memory.
  void onPause() {
    unawaited(smartTips?.pause());
    unawaited(voices.release());
  }

  void refreshDay() {
    final d = dayOf(_clock());
    if (d != today.value) today.value = d;
  }

  Future<void> updateSettings(AppSettings Function(AppSettings) change) async {
    final current = settings.value;
    var next = change(current);
    if (next.syncedPrefsDiffer(current)) {
      next = next.copyWith(prefsUpdatedAtMs: _clock().millisecondsSinceEpoch);
      sync?.schedule();
    }
    settings.value = next;
    await settingsRepo.save(next);
  }

  Future<void> _applyRemotePrefs(RemotePrefs prefs) async {
    final next = prefs.applyTo(settings.value);
    settings.value = next;
    await settingsRepo.save(next);
  }

  // --- Account -----------------------------------------------------------------

  /// Signs out. Practice stays on this device unless [removeLocalData].
  Future<void> signOut({bool removeLocalData = false}) async {
    await sync?.stop();
    await auth.signOut();
    if (removeLocalData) {
      await sessionRepo.clear();
      await audioStore.deleteAll();
      sessions.value = const [];
    }
  }

  /// Deletes the cloud copy of the user's data and their account. Practice
  /// on this device is kept. Returns an error message, or null on success.
  Future<String?> deleteAccount() async {
    final user = auth.user.value;
    final s = sync;
    if (user == null || s == null) return null;
    try {
      await s.remote.deleteAll(user.uid).timeout(const Duration(seconds: 30));
    } catch (e) {
      debugPrint('Could not delete cloud data: $e');
      return "Couldn't delete your cloud data. Check your connection and try again.";
    }
    await s.stop();
    final error = await auth.deleteAccount();
    if (error != null) return "Your cloud data was deleted, but the account itself wasn't: $error";
    return null;
  }

  /// Turns reminders on or off. Returns false if they couldn't be enabled.
  Future<bool> setReminders({required bool enabled, int? hour, int? minute}) async {
    final s = settings.value;
    final h = hour ?? s.reminderHour;
    final m = minute ?? s.reminderMinute;
    if (!enabled) {
      await reminders.cancel();
      await updateSettings((x) => x.copyWith(remindersEnabled: false, reminderHour: h, reminderMinute: m));
      return true;
    }
    final allowed = await reminders.requestPermission();
    final ok = allowed && await reminders.schedule(h, m);
    await updateSettings((x) => x.copyWith(remindersEnabled: ok, reminderHour: h, reminderMinute: m));
    return ok;
  }

  /// Analyses a finished take and saves it. Returns the saved session.
  Future<PracticeSession> completeTake({
    required PracticeMode mode,
    required RecordingResult take,
    required String title,
    String? category,
    String? refId,
    String? promptText,
    Drill? drill,
    String? topicTitle,
    List<String> topicJargon = const [],
    DateTime? at,
  }) async {
    final accent = settings.value.accent;
    final analysis = await analyzer.analyze(AnalysisInput(
      mode: mode,
      durationMs: take.durationMs,
      levels: take.levels,
      levelIntervalMs: take.levelIntervalMs,
      accent: accent,
      seed: stableHash(take.key),
      audioRef: take.audioRef,
      drill: drill,
      topicTitle: topicTitle,
      topicJargon: topicJargon,
    ));
    final session = PracticeSession(
      mode: mode,
      createdAt: at ?? _clock(),
      durationMs: take.durationMs,
      title: title,
      accent: accent,
      category: category,
      refId: refId,
      audioRef: take.audioRef,
      promptText: promptText,
      levels: take.levels,
      levelIntervalMs: take.levelIntervalMs,
      analysis: analysis,
    );
    final saved = await sessionRepo.save(session);
    sessions.value = [saved, ...sessions.value]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    refreshDay();
    sync?.schedule();
    // Results show straight away; smart tips arrive when the model is done.
    if (smartTipsOn && SmartTipsPrompt.unavailableReason(saved) == null) unawaited(writeSmartTips(saved));
    return saved;
  }

  /// Has the on-device model write personal tips for [session], then saves
  /// them into it (and syncs them, like the rest of its analysis).
  Future<void> writeSmartTips(PracticeSession session) async {
    final service = smartTips;
    if (service == null || session.id == null) return;
    final result = await service.write(session);
    if (result == null) return;
    // It may have been deleted, or synced from elsewhere, meanwhile.
    final current = sessionById(session.id!);
    final analysis = current?.analysis;
    if (current == null || analysis == null) return;
    final updated = current.copyWith(
      analysis: analysis.copyWith(smartTips: result.tips, smartTipsBy: result.model),
      updatedAt: _clock(),
    );
    try {
      await sessionRepo.save(updated);
    } catch (e) {
      debugPrint('Could not save smart tips: $e');
      return;
    }
    sessions.value = [for (final s in sessions.value) s.id == updated.id ? updated : s];
    sync?.schedule();
  }

  /// Turns smart tips on or off for new takes.
  Future<void> setSmartTips(bool on) => updateSettings((x) => x.copyWith(smartTips: on));

  /// Deletes the smart tips model and turns smart tips off. Tips already
  /// written stay with their takes.
  Future<void> removeSmartTipsModel() async {
    await setSmartTips(false);
    await smartTips?.removeModel();
  }

  PracticeSession? sessionById(int id) {
    for (final s in sessions.value) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// Best overall score per content id, for library badges.
  Map<String, int> bestScores() {
    final out = <String, int>{};
    for (final s in sessions.value) {
      final id = s.refId;
      final score = s.analysis?.metrics.overallScore;
      if (id == null || score == null) continue;
      if ((out[id] ?? -1) < score) out[id] = score;
    }
    return out;
  }

  Future<void> deleteSession(PracticeSession session) async {
    if (session.id == null) return;
    smartTips?.drop(session.id!);
    await sessionRepo.delete(session.id!);
    await audioStore.delete(session.audioRef);
    sessions.value = sessions.value.where((s) => s.id != session.id).toList();
    sync?.schedule();
  }

  /// Deletes all practice. When signed in, the cloud copies are deleted too
  /// (on the next sync); when signed out, only this device is affected.
  Future<void> deleteAllData() async {
    smartTips?.dropAll();
    if (sync?.active ?? false) {
      for (final s in await sessionRepo.all()) {
        if (s.id != null) await sessionRepo.delete(s.id!);
      }
      sync!.schedule();
    } else {
      await sessionRepo.clear();
    }
    await audioStore.deleteAll();
    sessions.value = const [];
  }
}
