// Runs the real speech model on the fixture recording. It needs the model
// files (about 75 MB), so it is skipped unless you point it at them:
//
//   JUST_ECHO_SPEECH_MODEL_DIR=/path/to/zipformer-gigaspeech flutter test test/on_device_model_test.dart
//
// The folder must hold the four files named in SpeechModelCatalog.recommended
// (an installed app keeps them in its no_backup/speech_models folder).
@Tags(['model'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_echo/data/models/analysis.dart';
import 'package:just_echo/data/models/content.dart';
import 'package:just_echo/data/models/session.dart';
import 'package:just_echo/services/analysis/asr/on_device_transcriber.dart';
import 'package:just_echo/services/analysis/asr/sherpa_engine.dart';
import 'package:just_echo/services/analysis/asr/speech_model_catalog.dart';
import 'package:just_echo/services/analysis/asr/wav_reader.dart';
import 'package:just_echo/services/analysis/speech_analyzer.dart';
import 'package:just_echo/services/analysis/text_utils.dart';
import 'package:just_echo/services/coach/rule_based_coach.dart';
import 'package:path/path.dart' as p;

const fixture = 'test/fixtures/indian_english_um.wav';

/// The sherpa-onnx plugin's native library folder for this host, from the
/// package config (the app bundles them; `flutter test` doesn't).
String? hostLibraryDir() {
  final config = jsonDecode(File('.dart_tool/package_config.json').readAsStringSync()) as Map<String, dynamic>;
  final platform = Platform.isWindows ? 'windows' : Platform.isLinux ? 'linux' : Platform.isMacOS ? 'macos' : null;
  if (platform == null) return null;
  for (final pkg in config['packages'] as List) {
    if ((pkg as Map)['name'] == 'sherpa_onnx_$platform') {
      final root = Uri.parse(pkg['rootUri'] as String).toFilePath();
      return p.join(root, platform);
    }
  }
  return null;
}

void main() {
  final dir = Platform.environment['JUST_ECHO_SPEECH_MODEL_DIR'];
  setUpAll(() => SherpaEngine.libraryDir = hostLibraryDir());

  test('transcribes real Indian English on the device, keeping the "um"', () async {
    final spec = SpeechModelCatalog.recommended;
    final audio = WavReader.decode(File(fixture).readAsBytesSync());
    final levels = audio.loudnessLevels();
    final analyzer = SpeechAnalyzer(
      transcriber: OnDeviceTranscriber(spec: spec, modelDir: dir!),
      coach: const RuleBasedCoach(),
    );
    final watch = Stopwatch()..start();
    final a = await analyzer.analyze(AnalysisInput(
      mode: PracticeMode.journal,
      durationMs: audio.durationMs,
      levels: levels,
      levelIntervalMs: 100,
      accent: Accent.india,
      seed: 1,
      audioRef: fixture,
    ));
    watch.stop();
    final text = a.words.map((w) => normalizeWord(w.text)).join(' ');
    // ignore: avoid_print
    print('Heard in ${watch.elapsedMilliseconds} ms: $text');

    expect(a.isPreview, isFalse);
    expect(a.engine, spec.name);
    for (final w in ['um', 'keep', 'trying', 'different', 'recipes', 'things', 'learned', 'butter', 'masala']) {
      expect(text.split(' '), contains(w));
    }
    expect(a.markers.where((m) => m.type == MarkerType.filler).map((m) => m.label), contains('"um"'));
    // Timings are real and in order, inside the recording.
    for (var i = 1; i < a.words.length; i++) {
      expect(a.words[i].startMs, greaterThanOrEqualTo(a.words[i - 1].startMs));
    }
    expect(a.words.first.startMs, lessThan(1500));
    expect(a.words.last.endMs, lessThanOrEqualTo(audio.durationMs + 300));
    expect(a.words.every((w) => w.confidence > 0 && w.confidence <= 1), isTrue);
    // Per-token scores come through the raw result (not all 1.0).
    expect(a.words.where((w) => w.confidence < 0.95), isNotEmpty);
    // ignore: avoid_print
    print([for (final w in a.words) '${w.text}@${w.startMs}-${w.endMs}:${(w.confidence * 100).round()}'].join(' '));
    expect(a.metrics.wpm, inInclusiveRange(100, 260));
  }, skip: dir == null ? 'Set JUST_ECHO_SPEECH_MODEL_DIR to run the real model' : false);
}
