/// Small text helpers shared by the analysis code.
library;

final _edgePunctuation = RegExp(r"^[^a-z0-9']+|[^a-z0-9']+$");

/// Lowercases and strips surrounding punctuation: `"Hello,"` -> `hello`.
String normalizeWord(String word) =>
    word.toLowerCase().replaceAll('’', "'").replaceAll(_edgePunctuation, '');

/// Splits text into words, keeping punctuation attached for display.
List<String> splitWords(String text) => text
    .split(RegExp(r'\s+'))
    .where((w) => normalizeWord(w).isNotEmpty)
    .toList();

/// Rough English syllable count, good enough for spotting long words.
int syllableCount(String word) {
  var w = normalizeWord(word).replaceAll("'", '');
  if (w.isEmpty) return 0;
  if (w.length <= 3) return 1;
  w = w.replaceAll(RegExp(r'(?:[^laeiouy]es|ed|[^laeiouy]e)$'), '');
  w = w.replaceAll(RegExp(r'^y'), '');
  final groups = RegExp(r'[aeiouy]{1,2}').allMatches(w).length;
  return groups < 1 ? 1 : groups;
}

/// Levenshtein distance between two short strings.
int editDistance(String a, String b) {
  if (a == b) return 0;
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;
  var prev = List<int>.generate(b.length + 1, (i) => i);
  var cur = List<int>.filled(b.length + 1, 0);
  for (var i = 1; i <= a.length; i++) {
    cur[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
      final del = prev[j] + 1;
      final ins = cur[j - 1] + 1;
      final sub = prev[j - 1] + cost;
      cur[j] = del < ins ? (del < sub ? del : sub) : (ins < sub ? ins : sub);
    }
    final t = prev;
    prev = cur;
    cur = t;
  }
  return prev[b.length];
}

/// Formats milliseconds as `m:ss`.
String formatClock(int ms) {
  final totalSeconds = (ms / 1000).floor();
  final m = totalSeconds ~/ 60;
  final s = totalSeconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

/// Formats milliseconds as seconds with one decimal: `2.4 s`.
String formatSeconds(int ms) => '${(ms / 1000).toStringAsFixed(1)} s';

/// Stable 31-bit hash for seeding, independent of Dart's hashCode.
int stableHash(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0x7fffffff;
  }
  return h;
}
