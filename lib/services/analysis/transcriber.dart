import '../../data/models/analysis.dart';
import '../../data/models/session.dart';
import 'voice_activity.dart';

/// What a transcriber gets to work with.
class TranscriptionRequest {
  const TranscriptionRequest({
    required this.mode,
    required this.voice,
    required this.durationMs,
    required this.seed,
    this.audioRef,
    this.scriptWords = const [],
    this.focusWords = const [],
    this.topic,
  });

  final PracticeMode mode;

  /// Speech/silence map from the real recording.
  final VoiceActivity voice;
  final int durationMs;

  /// Stable per-recording seed, so re-analysing gives the same result.
  final int seed;

  /// Audio location (file path or blob URL) for engines that read audio.
  final String? audioRef;

  /// Shadowing: the words the speaker was asked to say.
  final List<String> scriptWords;

  /// Shadowing: tricky words in the script.
  final List<String> focusWords;

  /// ELI5: the topic being explained.
  final String? topic;
}

/// Turns a recording into timed words.
///
/// v1 ships [PreviewTranscriber]. A real on-device engine (for example a
/// Whisper or sherpa-onnx model on native, the browser's speech recognition
/// on web) implements this same interface and needs nothing else changed.
abstract class Transcriber {
  /// Shown in the results, e.g. "Preview".
  String get engineName;

  /// True when words are sample text rather than real recognition.
  bool get isPreview;

  Future<List<TranscriptWord>> transcribe(TranscriptionRequest request);
}
