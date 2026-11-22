import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import 'speech_model_manager_io.dart' if (dart.library.js_interop) 'speech_model_manager_web.dart' as impl;
import 'speech_models.dart';

enum ModelPhase {
  /// This platform can't run the on-device model (web).
  unsupported,

  /// Not downloaded.
  absent,
  downloading,

  /// Partly downloaded; downloading again resumes.
  paused,
  installed,

  /// The last download attempt failed; downloading again resumes.
  failed,
}

class ModelStatus {
  const ModelStatus(this.phase, {this.receivedBytes = 0, this.totalBytes = 0, this.error});

  final ModelPhase phase;
  final int receivedBytes;
  final int totalBytes;

  /// Why the last download failed, in plain words.
  final String? error;

  double get fraction => totalBytes <= 0 ? 0 : (receivedBytes / totalBytes).clamp(0.0, 1.0);

  @override
  String toString() => 'ModelStatus($phase, $receivedBytes/$totalBytes${error == null ? '' : ', $error'})';
}

/// Owns the optional speech model: whether it's on the device, and the
/// explicit, resumable download that puts it there.
abstract class SpeechModelManager {
  factory SpeechModelManager(SpeechModelSpec spec) = impl.PlatformSpeechModelManager;

  SpeechModelSpec get spec;

  /// Current state; listen to show download progress.
  Signal<ModelStatus> get status;

  /// Folder holding the model files, or null until installed.
  String? get installedDir;

  /// Re-reads what's on disk. Call once at start-up.
  Future<void> refresh();

  /// Starts or resumes the download. Completes when it stops for any reason.
  Future<void> download();

  /// Stops the download, keeping what has arrived.
  void pause();

  /// Deletes the model (and any partial download).
  Future<void> remove();
}
