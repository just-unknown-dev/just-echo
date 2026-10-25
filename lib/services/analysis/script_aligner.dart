import '../../data/models/analysis.dart';
import 'text_utils.dart';

/// Compares a drill script with what was said, word by word.
///
/// Uses a word-level edit-distance alignment. Near-misses (one letter off
/// on longer words) count as said-but-unclear rather than wrong.
class ScriptAligner {
  /// Confidence below this marks a correctly matched word as mumbled.
  static const mumbleConfidence = 0.6;

  /// [script] is the expected words in order; [spoken] should exclude fillers.
  static List<ScriptWordResult> align(List<String> script, List<TranscriptWord> spoken) {
    // Spelling-folded, so "colour" in the script matches a heard "color".
    final exp = [for (final w in script) spellingKey(normalizeWord(w))];
    final got = [for (final w in spoken) spellingKey(normalizeWord(w.text))];
    final n = exp.length;
    final m = got.length;

    bool close(String a, String b) =>
        a == b || (a.length >= 5 && b.length >= 5 && editDistance(a, b) <= 1);

    // dp[i][j] = cost of aligning exp[0..i) with got[0..j).
    final dp = List.generate(n + 1, (_) => List<int>.filled(m + 1, 0));
    for (var i = 0; i <= n; i++) {
      dp[i][0] = i;
    }
    for (var j = 0; j <= m; j++) {
      dp[0][j] = j;
    }
    for (var i = 1; i <= n; i++) {
      for (var j = 1; j <= m; j++) {
        final sub = dp[i - 1][j - 1] + (close(exp[i - 1], got[j - 1]) ? 0 : 1);
        final del = dp[i - 1][j] + 1; // script word missed
        final ins = dp[i][j - 1] + 1; // extra spoken word
        dp[i][j] = sub < del ? (sub < ins ? sub : ins) : (del < ins ? del : ins);
      }
    }

    // Backtrace.
    final out = <ScriptWordResult>[];
    var i = n, j = m;
    while (i > 0 || j > 0) {
      if (i > 0 && j > 0) {
        final isClose = close(exp[i - 1], got[j - 1]);
        if (dp[i][j] == dp[i - 1][j - 1] + (isClose ? 0 : 1)) {
          final word = spoken[j - 1];
          final ScriptMatch match;
          if (!isClose) {
            match = ScriptMatch.swapped;
          } else if (exp[i - 1] != got[j - 1] || word.confidence < mumbleConfidence) {
            match = ScriptMatch.mumbled;
          } else {
            match = ScriptMatch.correct;
          }
          out.add(ScriptWordResult(
            expected: script[i - 1],
            match: match,
            heard: match == ScriptMatch.correct ? null : word.text,
            atMs: word.startMs,
          ));
          i--;
          j--;
          continue;
        }
      }
      if (i > 0 && (j == 0 || dp[i][j] == dp[i - 1][j] + 1)) {
        out.add(ScriptWordResult(expected: script[i - 1], match: ScriptMatch.missed));
        i--;
      } else {
        j--; // extra spoken word; not part of the script view
      }
    }
    return out.reversed.toList();
  }

  /// Percentage score: correct words count fully, mumbled ones half.
  static int accuracy(List<ScriptWordResult> results) {
    if (results.isEmpty) return 0;
    var points = 0.0;
    for (final r in results) {
      if (r.match == ScriptMatch.correct) points += 1;
      if (r.match == ScriptMatch.mumbled) points += 0.5;
    }
    return (points / results.length * 100).round();
  }
}
