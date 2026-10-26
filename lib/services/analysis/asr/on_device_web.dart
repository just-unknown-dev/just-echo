import '../transcriber.dart';
import 'speech_model_manager.dart';

/// No on-device model on web: analysis stays in preview.
Transcriber? createOnDeviceTranscriber(SpeechModelManager model, String modelDir) => null;
