import 'package:flutter/foundation.dart';

import 'asr/speech_model_manager.dart';
import 'preview_transcriber.dart';
import 'transcriber.dart';

/// Builds the on-device engine for an installed model folder.
typedef OnDeviceFactory = Transcriber? Function(SpeechModelManager model, String modelDir);

/// Uses on-device recognition once the speech model is installed, and the
/// preview until then. If recognition fails for a take (for example a
/// recording that isn't WAV), that take falls back to the preview; the
/// [Transcript] says which engine was used, so the results label it honestly.
class AutoTranscriber implements Transcriber {
  AutoTranscriber({
    required this.model,
    required OnDeviceFactory? onDevice,
    this.preview = const PreviewTranscriber(),
  }) : _factory = onDevice;

  final SpeechModelManager? model;
  final PreviewTranscriber preview;
  final OnDeviceFactory? _factory;

  String? _engineDir;
  Transcriber? _engine;

  /// Why the last on-device attempt failed, if it did.
  Object? lastError;

  Transcriber? get _current {
    final m = model;
    final dir = m?.installedDir;
    if (m == null || dir == null || _factory == null) return null;
    if (_engineDir != dir) {
      _engineDir = dir;
      _engine = _factory(m, dir);
    }
    return _engine;
  }

  @override
  String get engineName => _current?.engineName ?? preview.engineName;

  @override
  bool get isPreview => _current == null;

  @override
  Future<Transcript> transcribe(TranscriptionRequest request) async {
    final engine = _current;
    if (engine != null) {
      try {
        final t = await engine.transcribe(request);
        lastError = null;
        return t;
      } catch (e, st) {
        lastError = e;
        debugPrint('On-device recognition failed, using the preview: $e\n$st');
      }
    }
    return preview.transcribe(request);
  }
}
