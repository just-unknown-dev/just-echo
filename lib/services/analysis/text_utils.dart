/// Small text helpers shared by the analysis code.
library;

final _edgePunctuation = RegExp(r"^[^a-z0-9']+|[^a-z0-9']+$");

/// Lowercases and strips surrounding punctuation: `"Hello,"` -> `hello`.
String normalizeWord(String word) =>
    word.toLowerCase().replaceAll('’', "'").replaceAll(_edgePunctuation, '');

/// British/Indian -> US endings, first match wins. Applied to both sides of
/// a comparison, so the direction doesn't matter.
final _spellingRules = <(RegExp, String)>[
  (RegExp(r'^practis(e|ed|es|ing)$'), r'practic$1'),
  (RegExp(r'isation(s?)$'), r'ization$1'),
  (RegExp(r'is(e|ed|es|ing|er|ers)$'), r'iz$1'),
  (RegExp(r'ys(e|ed|es|ing)$'), r'yz$1'),
  (RegExp(r'([^aeiou])tre(s?)$'), r'$1ter$2'),
  (RegExp(r'(lic|def|off|pret)ence(s?)$'), r'$1ense$2'),
  (RegExp(r'ogue(s?)$'), r'og$1'),
  (RegExp(r'amme(s?)$'), r'am$1'),
  (RegExp(r'ell(ed|ing|er|ers)$'), r'el$1'),
  (RegExp(r'our(s|ed|ing|ite|ites|able|er|ers|ful)?$'), r'or$1'),
];

/// Folds common British/Indian and US spellings together ("colour" and
/// "color", "organise" and "organize", "centre" and "center") so either
/// spelling counts as the same word. For matching only, never for display.
/// Takes a word already passed through [normalizeWord].
String spellingKey(String word) {
  // Short words are left alone: "four", "your", "hour" must not change.
  if (word.length < 6) return word;
  for (final (pattern, replacement) in _spellingRules) {
    final m = pattern.firstMatch(word);
    if (m == null) continue;
    var out = replacement;
    for (var g = m.groupCount; g >= 1; g--) {
      out = out.replaceAll('\$$g', m.group(g) ?? '');
    }
    return word.substring(0, m.start) + out;
  }
  return word;
}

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
