/// Finds speech and silence in a loudness envelope. Runs on the real
/// recording on every platform, with no speech model needed.
library;

class TimeSpan {
  const TimeSpan(this.startMs, this.endMs);
  final int startMs;
  final int endMs;
  int get durationMs => endMs - startMs;

  @override
  String toString() => 'TimeSpan($startMs-$endMs)';
}

class VoiceActivity {
  const VoiceActivity({
    required this.segments,
    required this.gaps,
    required this.durationMs,
  });

  static const empty = VoiceActivity(segments: [], gaps: [], durationMs: 0);

  /// Stretches of voice, in order.
  final List<TimeSpan> segments;

  /// Silences between voice segments (not counting leading/trailing silence).
  final List<TimeSpan> gaps;
  final int durationMs;

  int get speakingMs => segments.fold(0, (sum, s) => sum + s.durationMs);
  bool get hasSpeech => segments.isNotEmpty;

  /// Gaps long enough to count as a pause.
  List<TimeSpan> pauses({int minMs = VoiceActivityDetector.pauseMs}) =>
      gaps.where((g) => g.durationMs >= minMs).toList();
}

class VoiceActivityDetector {
  /// Silence shorter than this is treated as part of a word or phrase.
  static const mergeGapMs = 280;

  /// Voice bursts shorter than this are ignored (clicks, bumps).
  static const minSegmentMs = 150;

  /// A silence at least this long is a noticeable pause.
  static const pauseMs = 700;

  /// A silence at least this long is a freeze (lost train of thought).
  static const freezeMs = 2000;

  /// [levels] are 0..1 loudness values, one per [intervalMs].
  static VoiceActivity detect(List<double> levels, int intervalMs) {
    final durationMs = levels.length * intervalMs;
    if (levels.length < 3) {
      return VoiceActivity(segments: const [], gaps: const [], durationMs: durationMs);
    }

    final sorted = [...levels]..sort();
    double pct(double p) => sorted[((sorted.length - 1) * p).round()];
    final noise = pct(0.15);
    final peak = pct(0.95);
    if (peak - noise < 0.08) {
      // Essentially flat: silence or constant noise.
      return VoiceActivity(segments: const [], gaps: const [], durationMs: durationMs);
    }
    var threshold = noise + (peak - noise) * 0.3;
    if (threshold < noise + 0.06) threshold = noise + 0.06;

    // Raw voiced runs.
    final raw = <TimeSpan>[];
    int? runStart;
    for (var i = 0; i < levels.length; i++) {
      final voiced = levels[i] >= threshold;
      if (voiced && runStart == null) runStart = i;
      if (!voiced && runStart != null) {
        raw.add(TimeSpan(runStart * intervalMs, i * intervalMs));
        runStart = null;
      }
    }
    if (runStart != null) raw.add(TimeSpan(runStart * intervalMs, durationMs));

    // Merge runs separated by tiny gaps.
    final merged = <TimeSpan>[];
    for (final span in raw) {
      if (merged.isNotEmpty && span.startMs - merged.last.endMs < mergeGapMs) {
        merged[merged.length - 1] = TimeSpan(merged.last.startMs, span.endMs);
      } else {
        merged.add(span);
      }
    }

    final segments = merged.where((s) => s.durationMs >= minSegmentMs).toList();
    final gaps = <TimeSpan>[
      for (var i = 1; i < segments.length; i++)
        TimeSpan(segments[i - 1].endMs, segments[i].startMs),
    ];
    return VoiceActivity(segments: segments, gaps: gaps, durationMs: durationMs);
  }
}
