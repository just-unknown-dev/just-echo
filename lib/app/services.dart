import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_di/just_di.dart';

import '../data/storage/session_repository.dart';
import '../data/storage/settings_repository.dart';
import '../services/analysis/asr/asr_licences.dart';
import '../services/analysis/asr/on_device.dart';
import '../services/analysis/asr/speech_model_catalog.dart';
import '../services/analysis/asr/speech_model_manager.dart';
import '../services/analysis/auto_transcriber.dart';
import '../services/analysis/speech_analyzer.dart';
import '../services/audio/audio_store.dart';
import '../services/audio/reference_voice.dart';
import '../services/audio/voices/neural_tts.dart';
import '../services/audio/voices/voice_catalog.dart';
import '../services/audio/voices/voice_library.dart';
import '../services/audio/voices/voice_licences.dart';
import '../services/cloud/cloud_support.dart';
import '../services/cloud/firebase_cloud_auth.dart';
import '../services/cloud/firestore_remote_store.dart';
import '../services/cloud/sync_meta_store.dart';
import '../services/coach/rule_based_coach.dart';
import '../services/coach/smart/coach_model.dart';
import '../services/coach/smart/llama_text_generator.dart';
import '../services/coach/smart/smart_tips_licences.dart';
import '../services/coach/smart/smart_tips_service.dart';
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

  // Optional on-device speech recognition. Until the model is downloaded
  // (Settings), analysis runs in preview.
  SpeechModelManager? speechModel;
  registerSpeechLicences();
  if (!kIsWeb) {
    speechModel = SpeechModelManager(SpeechModelCatalog.recommended);
    await speechModel.refresh();
  }

  // Optional smart tips from an on-device language model, also downloaded
  // on request in Settings.
  SmartTipsService? smartTips;
  registerSmartTipsLicences();
  if (!kIsWeb) {
    final model = ModelManager<CoachModelSpec>(CoachModelCatalog.recommended, folder: 'coach_models');
    await model.refresh();
    smartTips = SmartTipsService(
      model: model,
      generator: (path) => LlamaTextGenerator(path, contextSize: model.spec.contextSize),
    );
  }

  // Reading voices: the device's own, plus free voice packs downloaded on
  // request in Settings (not on the web, which can't run them).
  registerVoiceLicences();
  final voicePacks = kIsWeb
      ? const <ModelManager<VoicePack>>[]
      : [for (final pack in VoiceCatalog.all) ModelManager<VoicePack>(pack, folder: 'voice_models/${pack.key}')];
  final voices = VoiceLibrary(
    packs: voicePacks,
    tts: kIsWeb ? null : NeuralTts(),
    readDeviceVoices: ReferenceVoice.deviceVoices,
  );
  await voices.refresh();

  final state = AppState(
    sessionRepo: sessions,
    settingsRepo: settings,
    audioStore: AudioStore(),
    analyzer: SpeechAnalyzer(
      transcriber: AutoTranscriber(model: speechModel, onDevice: createOnDeviceTranscriber),
      coach: const RuleBasedCoach(),
    ),
    reminders: ReminderService(),
    speechModel: speechModel,
    smartTips: smartTips,
    voices: voices,
  );
  if (CloudSupport.firebase) state.cloudStarting();
  // The device's voices are listed in the background; until then a saved
  // device voice is trusted.
  unawaited(voices.refreshDeviceVoices());

  JustDi.registerSingleton<AppState>(state);
  return state;
}

/// Starts the optional cloud in the background, after the first frame.
/// The app is fully usable meanwhile, and if this fails.
Future<void> connectCloud(AppState state) async {
  if (!await CloudSupport.start()) {
    state.cloudUnavailable();
    return;
  }
  SyncMetaStore meta = InMemorySyncMetaStore();
  try {
    meta = await JustStorageSyncMetaStore.open();
  } catch (e) {
    debugPrint('Sync bookmarks kept in memory: $e');
  }
  await state.attachCloud(auth: FirebaseCloudAuth(), remote: FirestoreRemoteStore(), meta: meta);
}

/// Shorthand for the app state.
AppState get appState => JustDi.get<AppState>();
