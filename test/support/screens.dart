// Shared setup for tests that render real screens to images: the bundled
// Material fonts (tests otherwise draw boxes) and an app state with the
// preview analyzer, in-memory storage and a fixed clock.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:just_di/just_di.dart';
import 'package:just_echo/app/app_state.dart';
import 'package:just_echo/data/models/content.dart';
import 'package:just_echo/data/models/settings.dart';
import 'package:just_echo/data/storage/session_repository.dart';
import 'package:just_echo/data/storage/settings_repository.dart';
import 'package:just_echo/services/analysis/preview_transcriber.dart';
import 'package:just_echo/services/analysis/speech_analyzer.dart';
import 'package:just_echo/services/audio/audio_store.dart';
import 'package:just_echo/services/coach/rule_based_coach.dart';
import 'package:just_echo/services/reminders/reminder_service.dart';

import 'cloud_fakes.dart';

/// Loads Roboto and Material Icons from the Flutter SDK cache.
Future<void> loadTestFonts() async {
  final sdk = File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.parent.path;
  final dir = Directory('$sdk/bin/cache/artifacts/material_fonts');
  Future<ByteData> read(String f) async => ByteData.sublistView(await File('${dir.path}/$f').readAsBytes());
  final roboto = FontLoader('Roboto')
    ..addFont(read('roboto-regular.ttf'))
    ..addFont(read('roboto-medium.ttf'))
    ..addFont(read('roboto-bold.ttf'))
    ..addFont(read('roboto-black.ttf'))
    ..addFont(read('roboto-italic.ttf'));
  await roboto.load();
  await (FontLoader('MaterialIcons')..addFont(read('materialicons-regular.otf'))).load();
}

/// The time every rendered screen believes it is.
final demoNow = DateTime(2026, 10, 25, 18, 5);

/// A fresh [AppState] registered with JustDi, backed by memory only.
Future<AppState> bootDemoState({
  required bool onboarded,
  AppThemeMode theme = AppThemeMode.light,
  Accent accent = Accent.us,
  FakeCloudAuth? auth,
  AudioStore? audioStore,
}) async {
  JustDi.reset();
  final state = AppState(
    auth: auth,
    remote: auth == null ? null : InMemoryRemoteStore(),
    sessionRepo: InMemorySessionRepository(),
    settingsRepo: InMemorySettingsRepository(
      AppSettings(onboardingDone: onboarded, themeMode: theme, accent: accent),
    ),
    audioStore: audioStore ?? AudioStore(),
    analyzer: SpeechAnalyzer(transcriber: const PreviewTranscriber(), coach: const RuleBasedCoach()),
    reminders: ReminderService(),
    clock: () => demoNow,
  );
  JustDi.registerSingleton<AppState>(state);
  await state.load();
  return state;
}
