import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_di/just_di.dart';
import 'package:just_echo/app/app_state.dart';
import 'package:just_echo/data/models/settings.dart';
import 'package:just_echo/data/storage/session_repository.dart';
import 'package:just_echo/data/storage/settings_repository.dart';
import 'package:just_echo/main.dart';
import 'package:just_echo/services/analysis/preview_transcriber.dart';
import 'package:just_echo/services/analysis/speech_analyzer.dart';
import 'package:just_echo/services/audio/audio_store.dart';
import 'package:just_echo/services/coach/rule_based_coach.dart';
import 'package:just_echo/services/reminders/reminder_service.dart';

Future<AppState> _bootState({required bool onboarded}) async {
  JustDi.reset();
  final state = AppState(
    sessionRepo: InMemorySessionRepository(),
    settingsRepo: InMemorySettingsRepository(AppSettings(onboardingDone: onboarded)),
    audioStore: AudioStore(),
    analyzer: SpeechAnalyzer(transcriber: const PreviewTranscriber(), coach: const RuleBasedCoach()),
    reminders: ReminderService(),
    clock: () => DateTime(2026, 10, 25, 9),
  );
  JustDi.registerSingleton<AppState>(state);
  await state.load();
  return state;
}

void main() {
  testWidgets('first launch shows onboarding', (tester) async {
    final state = await _bootState(onboarded: false);
    await tester.pumpWidget(JustEchoApp(state: state));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Hear how you really sound'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
  });

  testWidgets('home shows today\'s plan and tabs', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final state = await _bootState(onboarded: true);
    await tester.pumpWidget(JustEchoApp(state: state));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text("Today's warm-up"), findsOneWidget);
    expect(find.text('Good morning'), findsOneWidget);
    expect(find.text('Practice'), findsWidgets);

    await tester.tap(find.text('Practice').last);
    await tester.pumpAndSettle();
    expect(find.text('Pick a gym for your voice.'), findsOneWidget);

    await tester.tap(find.text('Progress').last);
    await tester.pumpAndSettle();
    expect(find.text('No practice yet'), findsOneWidget);
  });
}
