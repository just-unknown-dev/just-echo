import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;
import 'package:record/record.dart';

import 'audio_store.dart';

enum RecordingPhase { idle, starting, recording, denied, error }

class RecordingResult {
  const RecordingResult({
    required this.key,
    required this.audioRef,
    required this.durationMs,
    required this.levels,
    required this.levelIntervalMs,
  });

  /// Unique id for this take; also seeds the analysis.
  final String key;
  final String? audioRef;
  final int durationMs;
  final List<double> levels;
  final int levelIntervalMs;
}

/// Drives one microphone recording: permission, live levels, timing,
/// auto-stop. One instance per practice screen.
class RecordingController {
  RecordingController(this._store, {AudioRecorder Function()? recorderFactory})
      : _recorderFactory = recorderFactory ?? AudioRecorder.new;

  static const levelInterval = Duration(milliseconds: 100);

  /// dBFS mapped to 0: quieter than this reads as silence.
  static const floorDb = -60.0;

  final AudioStore _store;
  final AudioRecorder Function() _recorderFactory;
  AudioRecorder? _recorder;

  final phase = Signal(RecordingPhase.idle);
  final elapsedMs = Signal(0);

  /// Live loudness values (0..1). The same list grows; listen for changes.
  final levels = Signal<List<double>>(<double>[]);
  final errorMessage = Signal<String?>(null);

  final List<double> _levels = [];
  final Stopwatch _watch = Stopwatch();
  Timer? _ticker;
  StreamSubscription<Amplitude>? _ampSub;
  String _key = '';
  Duration? _maxDuration;
  VoidCallback? _onMaxReached;

  bool get isRecording => phase.value == RecordingPhase.recording;

  /// Starts recording. Returns false if permission was denied or the
  /// microphone could not be opened.
  Future<bool> start({Duration? maxDuration, VoidCallback? onMaxReached}) async {
    if (isRecording || phase.value == RecordingPhase.starting) return false;
    phase.value = RecordingPhase.starting;
    errorMessage.value = null;
    _maxDuration = maxDuration;
    _onMaxReached = onMaxReached;

    try {
      final recorder = _recorder ??= _recorderFactory();
      if (!await recorder.hasPermission()) {
        phase.value = RecordingPhase.denied;
        return false;
      }

      // 16 kHz mono WAV: small, lossless, and what on-device speech models want.
      var encoder = AudioEncoder.wav;
      var ext = 'wav';
      if (!await recorder.isEncoderSupported(AudioEncoder.wav)) {
        encoder = AudioEncoder.aacLc;
        ext = 'm4a';
      }
      _key = 'rec_${DateTime.now().millisecondsSinceEpoch}';
      final path = await _store.newRecordingPath(_key, ext);

      _levels.clear();
      levels.forceSet(_levels);
      elapsedMs.value = 0;

      await recorder.start(
        RecordConfig(encoder: encoder, sampleRate: 16000, numChannels: 1),
        path: path,
      );

      _ampSub = recorder.onAmplitudeChanged(levelInterval).listen((amp) {
        _levels.add(_normalise(amp.current));
        levels.forceSet(_levels);
      });
      _watch
        ..reset()
        ..start();
      _ticker = Timer.periodic(const Duration(milliseconds: 100), (_) {
        elapsedMs.value = _watch.elapsedMilliseconds;
        final max = _maxDuration;
        if (max != null && _watch.elapsed >= max) {
          _onMaxReached?.call();
        }
      });
      phase.value = RecordingPhase.recording;
      return true;
    } catch (e) {
      debugPrint('Recording failed to start: $e');
      errorMessage.value = 'Could not open the microphone. Check that one is connected '
          'and that Just Echo is allowed to use it.';
      phase.value = RecordingPhase.error;
      return false;
    }
  }

  /// Stops and returns the take, or null if nothing was recording.
  Future<RecordingResult?> stop() async {
    if (!isRecording) return null;
    _ticker?.cancel();
    _watch.stop();
    await _ampSub?.cancel();
    _ampSub = null;
    String? result;
    try {
      result = await _recorder?.stop();
    } catch (e) {
      debugPrint('Recording failed to stop cleanly: $e');
    }
    final durationMs = _watch.elapsedMilliseconds;
    elapsedMs.value = durationMs;
    phase.value = RecordingPhase.idle;

    final audioRef = await _store.finalize(result);
    final samples = List<double>.of(_levels);
    final interval = samples.isEmpty
        ? levelInterval.inMilliseconds
        : (durationMs / samples.length).round().clamp(20, 1000);
    return RecordingResult(
      key: _key,
      audioRef: audioRef,
      durationMs: durationMs,
      levels: samples,
      levelIntervalMs: interval,
    );
  }

  /// Stops and throws the take away.
  Future<void> cancel() async {
    _ticker?.cancel();
    _watch.stop();
    await _ampSub?.cancel();
    _ampSub = null;
    if (isRecording) {
      try {
        await _recorder?.cancel();
      } catch (_) {}
    }
    _levels.clear();
    levels.forceSet(_levels);
    elapsedMs.value = 0;
    phase.value = RecordingPhase.idle;
  }

  Future<void> dispose() async {
    await cancel();
    await _recorder?.dispose();
    _recorder = null;
    phase.dispose();
    elapsedMs.dispose();
    levels.dispose();
    errorMessage.dispose();
  }

  static double _normalise(double dbfs) {
    if (dbfs.isNaN || dbfs.isInfinite) return 0;
    return ((dbfs - floorDb) / -floorDb).clamp(0.0, 1.0);
  }
}
