// On-device speech recognition end to end, on an Android phone or emulator:
// downloads the real model through Settings (about 75 MB), analyses a real
// recording as if it had just been made, and opens its results.
//
// The recording is test/fixtures/indian_english_um.wav, copied into the
// app's private files first (debug builds only):
//
//   flutter build apk --debug && adb install -r build/app/outputs/flutter-apk/app-debug.apk
//   adb push test/fixtures/indian_english_um.wav /data/local/tmp/
//   adb shell "cat /data/local/tmp/indian_english_um.wav | run-as com.justunknown.justecho sh -c 'cat > files/indian_english_um.wav'"
//   flutter test integration_test/speech_recognition_test.dart -d <device>
//
// `flutter test` uninstalls the app when it finishes, so repeat the install
// and copy before each run.
//
// Moments worth a screenshot are marked by empty files in files/shots.

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:just_di/just_di.dart';
import 'package:just_echo/app/app_state.dart';
import 'package:just_echo/app/router.dart';
import 'package:just_echo/data/models/analysis.dart';
import 'package:just_echo/data/models/content.dart';
import 'package:just_echo/data/models/session.dart';
import 'package:just_echo/data/models/settings.dart';
import 'package:just_echo/data/storage/session_repository.dart';
import 'package:just_echo/data/storage/settings_repository.dart';
import 'package:just_echo/main.dart';
import 'package:just_echo/services/analysis/asr/on_device.dart';
import 'package:just_echo/services/analysis/asr/speech_model_catalog.dart';
import 'package:just_echo/services/analysis/asr/speech_model_manager.dart';
import 'package:just_echo/services/analysis/asr/wav_reader.dart';
import 'package:just_echo/services/analysis/auto_transcriber.dart';
import 'package:just_echo/services/analysis/speech_analyzer.dart';
import 'package:just_echo/services/analysis/text_utils.dart';
import 'package:just_echo/services/audio/audio_store.dart';
import 'package:just_echo/services/audio/recording_controller.dart';
import 'package:just_echo/services/coach/rule_based_coach.dart';
import 'package:just_echo/services/reminders/reminder_service.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Lets the UI catch up. (The home screen animates forever, so
/// pumpAndSettle would never return.)
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Marks a moment worth a screenshot: a file in files/shots that a host
/// script can watch for (print() output doesn't reach logcat in tests).
Future<void> shot(WidgetTester tester, String name) async {
  await settle(tester);
  await tester.runAsync(() async {
    final dir = Directory(p.join((await getApplicationSupportDirectory()).path, 'shots'));
    await dir.create(recursive: true);
    await File(p.join(dir.path, name)).writeAsString('');
    // Long enough for a host script polling over adb to take the picture.
    await Future<void>.delayed(const Duration(seconds: 6));
  });
}

/// Scrolls so [finder] sits near the top of the screen.
Future<void> reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 300, scrollable: find.byType(Scrollable).first);
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.1);
  await settle(tester);
}

/// Pumps until [done] or [timeout], letting real I/O run in between.
Future<void> pumpUntil(WidgetTester tester, bool Function() done, Duration timeout) async {
  final end = DateTime.now().add(timeout);
  while (!done() && DateTime.now().isBefore(end)) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await tester.pump();
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('download the model, analyse a real recording, no preview banner', (tester) async {
    final support = await getApplicationSupportDirectory();
    final fixture = File(p.join(support.path, 'indian_english_um.wav'));
    expect(fixture.existsSync(), isTrue, reason: 'copy the fixture into the app first (see top of file)');

    JustDi.reset();
    final model = SpeechModelManager(SpeechModelCatalog.recommended);
    // Start from scratch so the download itself is tested.
    await model.remove();
    await model.refresh();
    final audioStore = AudioStore();
    final state = AppState(
      sessionRepo: InMemorySessionRepository(),
      settingsRepo: InMemorySettingsRepository(const AppSettings(onboardingDone: true, accent: Accent.india)),
      audioStore: audioStore,
      analyzer: SpeechAnalyzer(
        transcriber: AutoTranscriber(model: model, onDevice: createOnDeviceTranscriber),
        coach: const RuleBasedCoach(),
      ),
      reminders: ReminderService(),
      speechModel: model,
    );
    JustDi.registerSingleton<AppState>(state);
    await state.load();
    await tester.pumpWidget(JustEchoApp(state: state));
    await settle(tester);

    // Settings: preview until the model is downloaded.
    GoRouter.of(tester.element(find.byType(Navigator).first)).go(Routes.settings);
    await settle(tester);
    final download = find.textContaining('Download (');
    await reveal(tester, find.text('Speech analysis: preview'));
    await shot(tester, 'settings_preview');
    expect(state.analyzer.transcriber.isPreview, isTrue);

    await tester.tap(download);
    await pumpUntil(tester, () => model.status.value.receivedBytes > 5000000, const Duration(minutes: 3));
    await reveal(tester, find.text('Downloading speech model'));
    await shot(tester, 'settings_downloading');
    final dl = Stopwatch()..start();
    await pumpUntil(
      tester,
      () => model.status.value.phase == ModelPhase.installed || model.status.value.phase == ModelPhase.failed,
      const Duration(minutes: 15),
    );
    // ignore: avoid_print
    print('Model download: ${model.status.value} after ${dl.elapsed.inSeconds}+ s');
    expect(model.status.value.phase, ModelPhase.installed);
    await reveal(tester, find.text('Speech recognition: on this device'));
    await shot(tester, 'settings_installed');
    expect(state.analyzer.transcriber.isPreview, isFalse);

    // A real recording, handled exactly as after the record button.
    const key = 'rec_fixture';
    final path = await audioStore.newRecordingPath(key, 'wav');
    await fixture.copy(path);
    final audio = WavReader.decode(File(path).readAsBytesSync());
    final take = RecordingResult(
      key: key,
      audioRef: path,
      durationMs: audio.durationMs,
      levels: audio.loudnessLevels(),
      levelIntervalMs: RecordingController.levelInterval.inMilliseconds,
    );
    final watch = Stopwatch()..start();
    late PracticeSession session;
    await tester.runAsync(() async {
      session = await state.completeTake(
        mode: PracticeMode.journal,
        take: take,
        title: 'What did you cook this week?',
        promptText: 'What did you cook this week?',
      );
    });
    watch.stop();
    final a = session.analysis!;
    final heard = a.words.map((w) => normalizeWord(w.text)).join(' ');
    // ignore: avoid_print
    print('Recognised ${audio.durationMs} ms of audio in ${watch.elapsedMilliseconds} ms '
        '(engine ${a.engine}, preview ${a.isPreview}): $heard');
    expect(a.isPreview, isFalse);
    expect(a.engine, SpeechModelCatalog.recommended.name);
    for (final w in ['um', 'trying', 'recipes', 'butter', 'masala']) {
      expect(heard.split(' '), contains(w));
    }
    expect(a.markers.any((m) => m.type == MarkerType.filler), isTrue);

    // Results: the real transcript, and no preview banner.
    GoRouter.of(tester.element(find.byType(Navigator).first)).go(Routes.session(session.id!));
    await settle(tester);
    expect(find.text('Preview analysis'), findsNothing);
    await shot(tester, 'results_top');
    final transcript = find.textContaining('recipes', findRichText: true).first;
    await tester.scrollUntilVisible(transcript, 300, scrollable: find.byType(Scrollable).first);
    await shot(tester, 'results_transcript');
  });
}
