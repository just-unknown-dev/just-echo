import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import 'speech_model_manager.dart';
import 'speech_models.dart';

/// The web build runs no downloaded models; analysis stays in preview.
class PlatformModelManager<S extends DownloadableModel> implements ModelManager<S> {
  PlatformModelManager(this.spec, {required String folder});

  @override
  final S spec;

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

class PlatformSpeechModelManager extends PlatformModelManager<SpeechModelSpec> implements SpeechModelManager {
  PlatformSpeechModelManager(super.spec) : super(folder: 'speech_models');
}
