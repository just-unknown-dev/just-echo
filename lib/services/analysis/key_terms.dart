import '../../data/content/word_lists.dart';
import 'text_utils.dart';

/// Picks out the terms in pasted notes that are worth explaining simply.
///
/// Rule-based: scores words and two-word phrases by frequency, length,
/// capitalisation (names, acronyms) and whether they're known jargon.
/// The optional on-device model can do this better later.
class KeyTermExtractor {
  static List<String> extract(String text, {int limit = 8}) {
    final rawWords = text
        .replaceAll(RegExp(r'[\r\n]+'), ' . ')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (rawWords.isEmpty) return const [];

    final scores = <String, double>{};
    final display = <String, String>{};

    void add(String key, String shown, double score) {
      scores[key] = (scores[key] ?? 0) + score;
      display.putIfAbsent(key, () => shown);
    }

    bool sentenceStart(int i) =>
        i == 0 || RegExp(r'[.!?:;]$').hasMatch(rawWords[i - 1]);

    bool isContent(String n) =>
        n.length >= 3 &&
        !stopWords.contains(n) &&
        !hardFillers.contains(n) &&
        !RegExp(r'^\d+$').hasMatch(n);

    for (var i = 0; i < rawWords.length; i++) {
      final raw = rawWords[i].replaceAll(RegExp(r'''^[^\w]+|[^\w]+$'''), '');
      final n = normalizeWord(raw);
      if (!isContent(n)) continue;

      var score = 1.0;
      final isAcronym = RegExp(r'^[A-Z]{2,6}s?$').hasMatch(raw);
      final isCapitalised = RegExp(r'^[A-Z][a-z]').hasMatch(raw) && !sentenceStart(i);
      if (isAcronym) score += 2.5;
      if (isCapitalised) score += 1.2;
      if (jargonAlternatives.containsKey(n)) score += 2;
      final syl = syllableCount(n);
      if (syl >= 3 && !commonLongWords.contains(n)) score += 0.8 * (syl - 2);
      add(n, isAcronym ? raw : n, score);

      // Two-word phrases of content words ("data pipeline").
      if (i + 1 < rawWords.length && !RegExp(r'[.,!?:;]$').hasMatch(rawWords[i])) {
        final raw2 = rawWords[i + 1].replaceAll(RegExp(r'''^[^\w]+|[^\w]+$'''), '');
        final n2 = normalizeWord(raw2);
        if (isContent(n2)) {
          add('$n $n2', '$n $n2', 0.9);
        }
      }
    }

    // Phrases only count if they repeat; otherwise they're noise.
    scores.removeWhere((k, v) => k.contains(' ') && v < 1.7);

    final ranked = scores.keys.toList()
      ..sort((a, b) => scores[b]!.compareTo(scores[a]!));

    final pickedKeys = <String>[];
    for (final key in ranked) {
      // Skip a word already covered by a chosen phrase, and vice versa.
      final words = key.split(' ');
      if (pickedKeys.any((p) {
        final pw = p.split(' ');
        return words.any(pw.contains);
      })) {
        continue;
      }
      pickedKeys.add(key);
      if (pickedKeys.length >= limit) break;
    }
    return [for (final k in pickedKeys) display[k]!];
  }
}
