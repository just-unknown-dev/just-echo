import '../voice_activity.dart';

/// One piece of a recording to recognise.
class AudioChunk {
  const AudioChunk({required this.core, required this.padded});

  /// The part this chunk is responsible for; chunks' cores tile the take.
  final TimeSpan core;

  /// [core] plus a little audio either side, which is what gets decoded.
  final TimeSpan padded;

  /// Whether a word starting at [ms] belongs to this chunk.
  bool owns(int ms, {required bool isLast}) =>
      ms >= core.startMs && (ms < core.endMs || (isLast && ms <= core.endMs));
}

/// Splits a recording into pieces short enough for the recogniser.
///
/// Offline models are trained on short utterances and some fail outright on
/// long input (the GigaSpeech Zipformer errors past ~45 s), so takes are cut
/// into pieces of at most [maxMs], preferably in the middle of a silence.
class ChunkPlanner {
  static const maxMs = 25000;

  /// A cut is looked for in the last [searchMs] before the limit.
  static const searchMs = 12000;

  /// Audio decoded on each side of a cut, so word edges aren't clipped.
  static const padMs = 300;

  static List<AudioChunk> plan(int durationMs, List<TimeSpan> gaps, {int max = maxMs}) {
    if (durationMs <= 0) return const [];
    final cores = <TimeSpan>[];
    var start = 0;
    while (durationMs - start > max) {
      final limit = start + max;
      // The widest silence in the search window; cut at its middle.
      TimeSpan? best;
      for (final g in gaps) {
        final mid = (g.startMs + g.endMs) ~/ 2;
        if (mid <= limit - searchMs || mid >= limit) continue;
        if (best == null || g.durationMs > best.durationMs) best = g;
      }
      final cut = best == null ? limit : (best.startMs + best.endMs) ~/ 2;
      cores.add(TimeSpan(start, cut));
      start = cut;
    }
    cores.add(TimeSpan(start, durationMs));
    return [
      for (final c in cores)
        AudioChunk(
          core: c,
          padded: TimeSpan(
            (c.startMs - padMs).clamp(0, durationMs),
            (c.endMs + padMs).clamp(0, durationMs),
          ),
        ),
    ];
  }
}
