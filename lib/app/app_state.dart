import 'package:flutter/foundation.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import '../data/models/content.dart';
import '../data/models/session.dart';
import '../data/models/settings.dart';
import '../data/storage/session_repository.dart';
import '../data/storage/settings_repository.dart';
import '../services/analysis/speech_analyzer.dart';
import '../services/analysis/text_utils.dart';
import '../services/audio/audio_store.dart';
import '../services/audio/recording_controller.dart';
import '../services/habits/habits.dart';
import '../services/reminders/reminder_service.dart';

/// App-wide state as signals: settings, session history and what's derived
/// from them (streak, today's plan).
class AppState {
  AppState({
    required this.sessionRepo,
    required this.settingsRepo,
    required this.audioStore,
    required this.analyzer,
    required this.reminders,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final SessionRepository sessionRepo;
  final SettingsRepository settingsRepo;
  final AudioStore audioStore;
  final SpeechAnalyzer analyzer;
  final ReminderService reminders;
  final DateTime Function() _clock;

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

  Future<void> load() async {
    settings.value = await settingsRepo.load();
    try {
      sessions.value = await sessionRepo.all();
    } catch (e) {
      debugPrint('Could not load sessions: $e');
    }
    loaded.value = true;
    // Windows reminders are scheduled a week at a time; top them up.
    final s = settings.value;
    if (s.remindersEnabled && reminders.supported) {
      await reminders.schedule(s.reminderHour, s.reminderMinute);
    }
  }

  void refreshDay() {
    final d = dayOf(_clock());
    if (d != today.value) today.value = d;
  }

  Future<void> updateSettings(AppSettings Function(AppSettings) change) async {
    final next = change(settings.value);
    settings.value = next;
    await settingsRepo.save(next);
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
    return saved;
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
    await sessionRepo.delete(session.id!);
    await audioStore.delete(session.audioRef);
    sessions.value = sessions.value.where((s) => s.id != session.id).toList();
  }

  Future<void> deleteAllData() async {
    await sessionRepo.clear();
    await audioStore.deleteAll();
    sessions.value = const [];
  }
}
