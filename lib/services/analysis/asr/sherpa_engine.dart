import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:ffi/ffi.dart';
import 'package:path/path.dart' as p;
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;
// The public getResult() drops per-token log-probs and durations; the raw
// JSON result has them. Pinned to one sherpa_onnx version in pubspec.yaml.
// ignore: implementation_imports
import 'package:sherpa_onnx/src/sherpa_onnx_bindings.dart' show SherpaOnnxBindings;

import '../voice_activity.dart';
import 'speech_models.dart';
import 'token_words.dart';
import 'wav_reader.dart';

/// Everything a background isolate needs to recognise one recording.
class SherpaJob {
  const SherpaJob({
    required this.modelDir,
    required this.kind,
    required this.encoder,
    required this.decoder,
    required this.joiner,
    required this.tokens,
    required this.wavPath,
    required this.chunks,
    required this.numThreads,
    this.libraryDir,
  });

  final String modelDir;
  final SpeechModelKind kind;
  final String encoder, decoder, joiner, tokens;

  /// The recording: a PCM WAV file, read inside the worker isolate.
  final String wavPath;

  /// Stretches to decode, in ms. One result is returned per chunk.
  final List<TimeSpan> chunks;
  final int numThreads;

  /// Folder with the native libraries, when they aren't bundled with the
  /// app (tests on the host). Null in the app.
  final String? libraryDir;

  factory SherpaJob.forModel(
    SpeechModelSpec spec,
    String modelDir,
    String wavPath,
    List<TimeSpan> chunks,
  ) => SherpaJob(
    modelDir: modelDir,
    kind: spec.kind,
    encoder: spec.encoder.name,
    decoder: spec.decoder.name,
    joiner: spec.joiner.name,
    tokens: spec.tokens.name,
    wavPath: wavPath,
    chunks: chunks,
    // Phones have 2-4 fast cores; more threads than that only adds contention.
    numThreads: Platform.numberOfProcessors >= 8 ? 4 : 2,
    libraryDir: SherpaEngine.libraryDir,
  );
}

/// Runs sherpa-onnx off the UI thread. The model is loaded per recording and
/// freed afterwards, so it holds no memory between takes.
class SherpaEngine {
  /// Set by host tests to load the plugin's own native libraries.
  static String? libraryDir;

  static Future<List<RecognizedSegment>> recognize(SherpaJob job) => Isolate.run(() => _run(job));

  static List<RecognizedSegment> _run(SherpaJob job) {
    final audio = WavReader.decode(File(job.wavPath).readAsBytesSync());
    final lib = job.libraryDir;
    if (lib != null && Platform.isWindows) {
      // Windows 11 has an older onnxruntime.dll in System32, which the
      // loader prefers to one beside sherpa-onnx; load the right one first.
      DynamicLibrary.open(p.join(lib, 'onnxruntime.dll'));
    }
    sherpa.initBindings(lib);
    String path(String name) => p.join(job.modelDir, name);
    final recognizer = sherpa.OfflineRecognizer(sherpa.OfflineRecognizerConfig(
      model: sherpa.OfflineModelConfig(
        transducer: sherpa.OfflineTransducerModelConfig(
          encoder: path(job.encoder),
          decoder: path(job.decoder),
          joiner: path(job.joiner),
        ),
        tokens: path(job.tokens),
        modelType: job.kind.sherpaModelType,
        numThreads: job.numThreads,
        debug: false,
      ),
      decodingMethod: 'greedy_search',
    ));
    final out = <RecognizedSegment>[];
    try {
      for (final c in job.chunks) {
        final samples = audio.slice(c.startMs, c.endMs);
        // Under ~0.3 s there's nothing to recognise, and tiny inputs can
        // trip some encoders.
        if (samples.length < audio.sampleRate * 3 ~/ 10) {
          out.add(RecognizedSegment(offsetMs: c.startMs, tokens: const [], timestamps: const []));
          continue;
        }
        final stream = recognizer.createStream();
        try {
          stream.acceptWaveform(samples: samples, sampleRate: audio.sampleRate);
          recognizer.decode(stream);
          out.add(_result(stream, c.startMs));
        } finally {
          stream.free();
        }
      }
    } finally {
      recognizer.free();
    }
    return out;
  }

  static RecognizedSegment _result(sherpa.OfflineStream stream, int offsetMs) {
    final getJson = SherpaOnnxBindings.getOfflineStreamResultAsJson;
    final json = getJson == null ? nullptr : getJson(stream.ptr);
    if (json == nullptr) return RecognizedSegment(offsetMs: offsetMs, tokens: const [], timestamps: const []);
    final Map<String, dynamic> r;
    try {
      r = jsonDecode(json.toDartString()) as Map<String, dynamic>;
    } finally {
      SherpaOnnxBindings.destroyOfflineStreamResultJson?.call(json);
    }
    List<double> nums(String key) => [for (final v in (r[key] as List?) ?? const []) (v as num).toDouble()];
    return RecognizedSegment(
      offsetMs: offsetMs,
      tokens: [for (final t in (r['tokens'] as List?) ?? const []) t as String],
      timestamps: nums('timestamps'),
      durations: nums('durations'),
      logProbs: nums('ys_log_probs'),
    );
  }
}
