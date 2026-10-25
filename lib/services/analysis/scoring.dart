import '../../data/models/session.dart';

class SpeechScores {
  const SpeechScores({
    required this.clarity,
    required this.flow,
    required this.pace,
    required this.overall,
  });

  static const zero = SpeechScores(clarity: 0, flow: 0, pace: 0, overall: 0);

  final int clarity;
  final int flow;
  final int pace;
  final int overall;
}

/// Turns raw counts into 0-100 scores. Deliberately forgiving: the goal is
/// a clear direction to improve, not a harsh grade.
class Scoring {
  /// Comfortable conversational pace when a drill doesn't set one.
  static int defaultTargetWpm(PracticeMode mode) => switch (mode) {
    PracticeMode.pronunciation => 140,
    PracticeMode.pacing => 140,
    PracticeMode.eli5 => 145,
    PracticeMode.journal => 140,
    PracticeMode.reading => 150,
  };

  static SpeechScores compute({
    required PracticeMode mode,
    required int wordCount,
    required int durationMs,
    required int fillerCount,
    required int freezeCount,
    required int backtrackCount,
    required int mumbleCount,
    required int wpm,
    required int targetWpm,
    int? accuracy,
    double? pauseHitRate,
    int? jargonCount,
  }) {
    if (wordCount == 0) return SpeechScores.zero;

    // Short drills: don't let one filler in 8 seconds look like 7 a minute.
    final minutes = (durationMs / 60000).clamp(0.5, double.infinity);

    var clarity = 100 - (mumbleCount / wordCount) * 250;
    if (accuracy != null) clarity = 0.5 * clarity + 0.5 * accuracy;

    final flow = 100 -
        (fillerCount / minutes) * 7 -
        freezeCount * 10 -
        (backtrackCount / minutes) * 6;

    final dev = (wpm - targetWpm).abs();
    final pace = dev <= 15 ? 100.0 : 100.0 - (dev - 15) * 2;

    final c = _clamp(clarity), f = _clamp(flow), p = _clamp(pace);
    final double overall = switch (mode) {
      PracticeMode.pronunciation => 0.5 * (accuracy ?? c) + 0.25 * c + 0.15 * f + 0.1 * p,
      PracticeMode.pacing =>
        0.3 * p + 0.3 * ((pauseHitRate ?? 0.5) * 100) + 0.2 * f + 0.2 * (accuracy ?? c),
      PracticeMode.eli5 =>
        0.35 * f + 0.25 * c + 0.2 * p + 0.2 * _clamp(100.0 - 15 * (jargonCount ?? 0)),
      PracticeMode.journal => 0.45 * f + 0.3 * c + 0.25 * p,
      PracticeMode.reading =>
        0.35 * (accuracy ?? c) + 0.25 * f + 0.2 * p + 0.2 * ((pauseHitRate ?? 0.5) * 100),
    };
    return SpeechScores(clarity: c, flow: f, pace: p, overall: _clamp(overall));
  }

  static int _clamp(double v) => v.isNaN ? 0 : v.clamp(0, 100).round();
}
