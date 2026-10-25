import 'package:flutter/foundation.dart';
import 'package:just_di/just_di.dart';

import '../data/storage/session_repository.dart';
import '../data/storage/settings_repository.dart';
import '../services/analysis/preview_transcriber.dart';
import '../services/analysis/speech_analyzer.dart';
import '../services/audio/audio_store.dart';
import '../services/coach/rule_based_coach.dart';
import '../services/reminders/reminder_service.dart';
import 'app_state.dart';

/// Registers app services with just_di. Call once before runApp.
Future<AppState> registerServices() async {
  JustDi.reset();

  SessionRepository sessions;
  try {
    sessions = await JustDbSessionRepository.open();
  } catch (e) {
    // Storage unavailable (e.g. private browsing): keep working in memory.
    debugPrint('Falling back to in-memory history: $e');
    sessions = InMemorySessionRepository();
  }

  SettingsRepository settings;
  try {
    settings = await JustStorageSettingsRepository.open();
  } catch (e) {
    debugPrint('Falling back to in-memory settings: $e');
    settings = InMemorySettingsRepository();
  }

  final state = AppState(
    sessionRepo: sessions,
    settingsRepo: settings,
    audioStore: AudioStore(),
    // Swap PreviewTranscriber for the on-device engine when it lands.
    analyzer: SpeechAnalyzer(
      transcriber: const PreviewTranscriber(),
      coach: const RuleBasedCoach(),
    ),
    reminders: ReminderService(),
  );

  JustDi.registerSingleton<AppState>(state);
  return state;
}

/// Shorthand for the app state.
AppState get appState => JustDi.get<AppState>();
