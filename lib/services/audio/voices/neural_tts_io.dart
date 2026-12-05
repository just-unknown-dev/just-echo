import 'dart:async';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import '../../analysis/asr/sherpa_engine.dart';
import 'neural_tts.dart';
import 'voice_catalog.dart';

class _Request {
  const _Request(this.id, this.model, this.text, this.speakerId, this.speed, this.libraryDir, this.threads);
  final int id;
  final NeuralModel model;
  final String text;
  final int speakerId;
  final double speed;
  final String? libraryDir;
  final int threads;
}

class _Reply {
  const _Reply(this.id, this.audio, this.error);
  final int id;
  final (TransferableTypedData, int, int, int)? audio;
  final String? error;
}

/// A worker isolate holding one loaded model; requests run one at a time.
class PlatformNeuralTts implements NeuralTts {
  /// A model left unused this long is freed (it takes a few hundred MB).
  static const idleTimeout = Duration(minutes: 2);

  SendPort? _toWorker;
  ReceivePort? _fromWorker;
  Future<void>? _starting;
  final _pending = <int, Completer<NeuralAudio>>{};
  var _nextId = 0;
  Timer? _idle;

  @override
  Future<NeuralAudio> speak(NeuralModel model, String text, {required int speakerId, required double speed}) async {
    _idle?.cancel();
    await (_starting ??= _start());
    final id = _nextId++;
    final done = _pending[id] = Completer<NeuralAudio>();
    _toWorker!.send(_Request(
      id,
      model,
      text,
      speakerId,
      speed,
      SherpaEngine.libraryDir,
      // Phones have 2-4 fast cores; more threads than that only adds contention.
      Platform.numberOfProcessors >= 8 ? 4 : 2,
    ));
    try {
      return await done.future;
    } finally {
      if (_pending.isEmpty) {
        _idle?.cancel();
        _idle = Timer(idleTimeout, () => unawaited(close()));
      }
    }
  }

  Future<void> _start() async {
    final fromWorker = _fromWorker = ReceivePort();
    final ready = Completer<SendPort>();
    fromWorker.listen((message) {
      if (message is SendPort) {
        ready.complete(message);
      } else if (message is _Reply) {
        final done = _pending.remove(message.id);
        final audio = message.audio;
        if (done == null) return;
        if (audio == null) {
          done.completeError(StateError(message.error ?? 'Speech failed'));
        } else {
          final (wav, durationMs, startMs, endMs) = audio;
          done.complete(NeuralAudio(wav.materialize().asUint8List(),
              durationMs: durationMs, voiceStartMs: startMs, voiceEndMs: endMs));
        }
      } else if (message is List) {
        // An uncaught error in the worker: [error, stack].
        _failAll('Voice engine stopped: ${message.first}');
        unawaited(close());
      }
    });
    await Isolate.spawn(_worker, fromWorker.sendPort, onError: fromWorker.sendPort, debugName: 'voices');
    _toWorker = await ready.future;
  }

  void _failAll(String error) {
    for (final c in _pending.values) {
      c.completeError(StateError(error));
    }
    _pending.clear();
  }

  @override
  Future<void> close() async {
    _idle?.cancel();
    final starting = _starting;
    if (starting == null) return;
    try {
      await starting;
    } catch (_) {}
    // Let queued requests finish, then free the model and stop.
    _toWorker?.send(null);
    _failAll('Voice engine closed');
    _fromWorker?.close();
    _toWorker = null;
    _fromWorker = null;
    _starting = null;
  }

  static void _worker(SendPort toMain) {
    final port = ReceivePort();
    toMain.send(port.sendPort);
    var bound = false;
    sherpa.OfflineTts? tts;
    String? loaded;
    port.listen((message) {
      if (message is! _Request) {
        tts?.free();
        port.close();
        Isolate.exit();
      }
      final r = message;
      try {
        if (!bound) {
          final lib = r.libraryDir;
          if (lib != null && Platform.isWindows) {
            // See SherpaEngine: prefer the onnxruntime.dll beside sherpa-onnx.
            DynamicLibrary.open(p.join(lib, 'onnxruntime.dll'));
          }
          sherpa.initBindings(lib);
          bound = true;
        }
        if (loaded != r.model.key) {
          tts?.free();
          tts = null;
          tts = _load(r.model, r.threads);
          loaded = r.model.key;
        }
        final audio = tts!.generate(text: r.text, sid: r.speakerId, speed: r.speed);
        if (audio.samples.isEmpty || audio.sampleRate <= 0) throw StateError('The voice produced no audio');
        final out = trimmedAudio(audio.samples, audio.sampleRate);
        toMain.send(_Reply(r.id, (TransferableTypedData.fromList([out.wav]), out.durationMs, out.voiceStartMs, out.voiceEndMs), null));
      } catch (e) {
        toMain.send(_Reply(r.id, null, '$e'));
      }
    });
  }

  static sherpa.OfflineTts _load(NeuralModel m, int threads) {
    String path(String name) => p.join(m.dir, name);
    final model = switch (m.engine) {
      VoiceEngine.kokoro => sherpa.OfflineTtsModelConfig(
        kokoro: sherpa.OfflineTtsKokoroModelConfig(
          model: path(m.model),
          voices: path('voices.bin'),
          tokens: path(m.tokens),
          dataDir: path(m.dataDir),
          lexicon: m.lexicon == null ? '' : path(m.lexicon!),
          lang: m.lang ?? '',
        ),
        numThreads: threads,
        debug: false,
      ),
      VoiceEngine.piper => sherpa.OfflineTtsModelConfig(
        vits: sherpa.OfflineTtsVitsModelConfig(model: path(m.model), tokens: path(m.tokens), dataDir: path(m.dataDir)),
        numThreads: threads,
        debug: false,
      ),
    };
    if (kDebugMode) debugPrint('Loading voice ${m.key}');
    return sherpa.OfflineTts(sherpa.OfflineTtsConfig(model: model));
  }
}
