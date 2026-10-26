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

/// Timed words, and which engine produced them.
class Transcript {
  const Transcript({required this.words, required this.engineName, required this.isPreview});

  final List<TranscriptWord> words;
  final String engineName;

  /// True when [words] are sample text rather than real recognition.
  final bool isPreview;
}

/// Turns a recording into timed words.
///
/// [PreviewTranscriber] lays sample text over the real voice activity.
/// [OnDeviceTranscriber] runs a downloaded speech model on the device, and
/// [AutoTranscriber] picks between them per recording (falling back to the
/// preview while the model isn't installed or if it fails).
abstract class Transcriber {
  /// The engine new recordings will use, e.g. "Preview". Shown in Settings.
  String get engineName;

  /// True while new recordings get sample text rather than real recognition.
  bool get isPreview;

  /// The [Transcript] says which engine was actually used for [request].
  Future<Transcript> transcribe(TranscriptionRequest request);
}
