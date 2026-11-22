import 'dart:io';
import 'dart:math';

import '../../../data/models/analysis.dart';
import '../transcriber.dart';
import '../voice_activity.dart';
import 'chunk_planner.dart';
import 'sherpa_engine.dart';
import 'speech_models.dart';
import 'token_words.dart';

typedef Recognize = Future<List<RecognizedSegment>> Function(SherpaJob job);

/// Real speech recognition with a downloaded model, entirely on the device.
///
/// Long takes are cut into pieces at pauses ([ChunkPlanner]); each piece is
/// decoded in a background isolate, and the words are put back on the
/// recording's timeline.
class OnDeviceTranscriber implements Transcriber {
  OnDeviceTranscriber({required this.spec, required this.modelDir, Recognize? recognize})
      : _recognize = recognize ?? SherpaEngine.recognize;

  final SpeechModelSpec spec;
  final String modelDir;
  final Recognize _recognize;

  @override
  String get engineName => spec.name;

  @override
  bool get isPreview => false;

  @override
  Future<Transcript> transcribe(TranscriptionRequest request) async {
    final path = request.audioRef;
    if (path == null || !path.toLowerCase().endsWith('.wav') || !File(path).existsSync()) {
      throw UnsupportedError('On-device recognition needs the WAV recording');
    }
    // The stopwatch length and the file can differ a little; decode to the end.
    final durationMs = max(request.durationMs, request.voice.durationMs) + 1000;
    final chunks = ChunkPlanner.plan(durationMs, request.voice.gaps);
    final segments = await _recognize(
      SherpaJob.forModel(spec, modelDir, path, [for (final c in chunks) c.padded]),
    );
    final words = TokenWords.fromSegments(
      segments,
      keep: (i, w) => i < chunks.length && chunks[i].owns(w.startMs, isLast: i == chunks.length - 1),
      confidenceKnee: spec.confidenceKnee,
    );
    return Transcript(words: clipToVoice(words, request.voice), engineName: engineName, isPreview: false);
  }

  /// A word's end can't run past the end of the stretch of voice it started
  /// in: model token times give starts, while pauses come from the recording.
  static List<TranscriptWord> clipToVoice(List<TranscriptWord> words, VoiceActivity voice) {
    if (voice.segments.isEmpty) return words;
    return [
      for (final w in words)
        () {
          final seg = _segmentAt(voice.segments, w.startMs);
          if (seg == null || w.endMs <= seg.endMs) return w;
          final end = max(seg.endMs, w.startMs + TokenWords.minWordMs);
          return TranscriptWord(text: w.text, startMs: w.startMs, endMs: end, confidence: w.confidence, tag: w.tag);
        }(),
    ];
  }

  /// The voice segment containing [ms] (with a little slack at its start,
  /// since level-based detection lags the first sound slightly).
  static TimeSpan? _segmentAt(List<TimeSpan> segments, int ms) {
    for (final s in segments) {
      if (ms >= s.startMs - 150 && ms <= s.endMs) return s;
    }
    return null;
  }
}
