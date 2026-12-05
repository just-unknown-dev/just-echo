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
  const ModelStatus(this.phase, {this.receivedBytes = 0, this.totalBytes = 0, this.error, this.unpacking = false});

  final ModelPhase phase;
  final int receivedBytes;
  final int totalBytes;

  /// Why the last download failed, in plain words.
  final String? error;

  /// While [ModelPhase.downloading]: an archive has arrived and is being
  /// unpacked.
  final bool unpacking;

  double get fraction => totalBytes <= 0 ? 0 : (receivedBytes / totalBytes).clamp(0.0, 1.0);

  @override
  String toString() =>
      'ModelStatus($phase, $receivedBytes/$totalBytes${unpacking ? ', unpacking' : ''}${error == null ? '' : ', $error'})';
}

/// Owns one optional model: whether it's on the device, and the explicit,
/// resumable download that puts it there.
abstract class ModelManager<S extends DownloadableModel> {
  /// Keeps the model in [folder] (one folder per kind of model). Other
  /// versions found there are deleted, so give each kind its own folder.
  factory ModelManager(S spec, {required String folder}) = impl.PlatformModelManager<S>;

  S get spec;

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

/// The optional speech recognition model.
abstract class SpeechModelManager implements ModelManager<SpeechModelSpec> {
  factory SpeechModelManager(SpeechModelSpec spec) = impl.PlatformSpeechModelManager;
}
