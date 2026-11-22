import '../transcriber.dart';
import 'on_device_transcriber.dart';
import 'speech_model_manager.dart';

Transcriber? createOnDeviceTranscriber(SpeechModelManager model, String modelDir) =>
    OnDeviceTranscriber(spec: model.spec, modelDir: modelDir);
