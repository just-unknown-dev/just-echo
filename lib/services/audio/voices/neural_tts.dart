import 'dart:typed_data';

import '../../../data/models/content.dart';
import 'neural_tts_io.dart' if (dart.library.js_interop) 'neural_tts_web.dart' as impl;
import 'voice_catalog.dart';

/// How to load one downloaded voice model.
class NeuralModel {
  const NeuralModel({
    required this.engine,
    required this.dir,
    required this.model,
    required this.tokens,
    required this.dataDir,
    this.lexicon,
    this.lang,
  });

  /// The pack's [accent]-specific model in its install folder [installDir].
  factory NeuralModel.of(VoicePack pack, String installDir, PackVoice voice) {
    final root = pack.root.isEmpty ? installDir : '$installDir/${pack.root}';
    return NeuralModel(
      engine: pack.engine,
      dir: root,
      model: pack.model,
      tokens: pack.tokens,
      dataDir: pack.dataDir,
      lexicon: pack.lexicons[voice.accent],
      lang: pack.engine == VoiceEngine.kokoro ? espeakVoice(voice.accent) : null,
    );
  }

  /// The eSpeak NG voice that spells out words missing from the lexicon.
  /// British English is its plain `en`: there is no voice named `en-gb`.
  static String espeakVoice(Accent accent) => switch (accent) {
    Accent.us => 'en-us',
    Accent.uk || Accent.india => 'en',
  };

  final VoiceEngine engine;

  /// Folder holding the files below.
  final String dir;
  final String model;
  final String tokens;
  final String dataDir;
  final String? lexicon;
  final String? lang;

  /// Same key, same loaded model.
  String get key => '${engine.name}|$dir|$model|$lexicon|$lang';
}

/// Speech from a downloaded voice: WAV audio, and where in it the voice
/// starts and stops (silence is trimmed to short margins).
class NeuralAudio {
  const NeuralAudio(this.wav, {required this.durationMs, required this.voiceStartMs, required this.voiceEndMs});
  final Uint8List wav;
  final int durationMs;
  final int voiceStartMs;
  final int voiceEndMs;
}

/// Runs downloaded voice models (sherpa-onnx) off the UI thread. One model
/// stays loaded between calls and is freed after a while unused.
abstract class NeuralTts {
  factory NeuralTts() = impl.PlatformNeuralTts;

  /// [text] spoken by speaker [speakerId] of [model]; [speed] 1.0 is normal.
  Future<NeuralAudio> speak(NeuralModel model, String text, {required int speakerId, required double speed});

  /// Frees the loaded model now (it loads again on the next [speak]).
  Future<void> close();
}

/// 16-bit mono PCM WAV of [samples] (-1..1).
Uint8List encodeWav(Float32List samples, int sampleRate) {
  final data = ByteData(44 + samples.length * 2);
  void ascii(int at, String s) {
    for (var i = 0; i < s.length; i++) {
      data.setUint8(at + i, s.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  data.setUint32(4, 36 + samples.length * 2, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little); // PCM
  data.setUint16(22, 1, Endian.little); // mono
  data.setUint32(24, sampleRate, Endian.little);
  data.setUint32(28, sampleRate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  ascii(36, 'data');
  data.setUint32(40, samples.length * 2, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    data.setInt16(44 + i * 2, (samples[i].clamp(-1.0, 1.0) * 32767).round(), Endian.little);
  }
  return data.buffer.asUint8List();
}

/// Trims silence from [samples] to [leadMs] before the voice and [tailMs]
/// after it, and encodes the rest.
NeuralAudio trimmedAudio(Float32List samples, int sampleRate, {int leadMs = 60, int tailMs = 280}) {
  const threshold = 0.01;
  var first = 0;
  while (first < samples.length && samples[first].abs() < threshold) {
    first++;
  }
  var last = samples.length - 1;
  while (last > first && samples[last].abs() < threshold) {
    last--;
  }
  if (first >= samples.length) {
    return NeuralAudio(encodeWav(samples, sampleRate),
        durationMs: samples.length * 1000 ~/ sampleRate, voiceStartMs: 0, voiceEndMs: 0);
  }
  final from = (first - leadMs * sampleRate ~/ 1000).clamp(0, samples.length);
  final to = (last + 1 + tailMs * sampleRate ~/ 1000).clamp(from, samples.length);
  final kept = Float32List.sublistView(samples, from, to);
  int ms(int n) => n * 1000 ~/ sampleRate;
  return NeuralAudio(
    encodeWav(kept, sampleRate),
    durationMs: ms(kept.length),
    voiceStartMs: ms(first - from),
    voiceEndMs: ms(last + 1 - from),
  );
}
