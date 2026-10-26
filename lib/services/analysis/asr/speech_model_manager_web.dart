import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import 'speech_model_manager.dart';
import 'speech_models.dart';

/// The web build has no on-device model; analysis stays in preview.
class PlatformSpeechModelManager implements SpeechModelManager {
  PlatformSpeechModelManager(this.spec);

  @override
  final SpeechModelSpec spec;

  @override
  late final status = Signal(ModelStatus(ModelPhase.unsupported, totalBytes: spec.totalBytes));

  @override
  String? get installedDir => null;

  @override
  Future<void> refresh() async {}

  @override
  Future<void> download() async {}

  @override
  void pause() {}

  @override
  Future<void> remove() async {}
}
