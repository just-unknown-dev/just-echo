import '../../data/content/word_lists.dart';
import '../../data/models/analysis.dart';
import 'text_utils.dart';

/// Rule-based detectors that read a timed transcript. They work the same
/// whether the transcript comes from the preview generator or a real
/// on-device speech model.
class SpeechDetectors {
  /// A gap between words at least this long counts as a phrase boundary.
  static const boundaryGapMs = 300;

  /// Words-per-minute inside a short window that counts as rushing.
  static const rushedWpm = 190;

  static const _likeBefore = {
    'was', 'is', "it's", "i'm", "he's", "she's", "they're", 'were', 'and',
    'so', 'just', 'but', 'um', 'uh', 'totally', 'really',
  };
  static const _likeNotBefore = {
    'a', 'an', 'the', 'this', 'that', 'to', 'it', 'me', 'you', 'him', 'her',
    'them', 'us', 'my', 'your', 'his', 'their', 'our', 'what', 'how',
  };
  static const _alwaysSoft = {'basically', 'literally', 'totally', 'honestly'};

  /// Soft fillers that only count when they open a phrase ("So, ...").
  static const _openerSoft = {'so', 'well', 'right', 'okay', 'ok', 'actually', 'anyway'};

  /// Tags fillers and returns one marker per filler (phrases count once).
  static ({List<TranscriptWord> words, List<SpeechMarker> markers}) fillers(
    List<TranscriptWord> words,
  ) {
    final out = [...words];
    final markers = <SpeechMarker>[];
    final norm = [for (final w in words) normalizeWord(w.text)];

    bool atBoundary(int i) =>
        i == 0 || words[i].startMs - words[i - 1].endMs >= boundaryGapMs;

    var i = 0;
    while (i < out.length) {
      // Multi-word filler phrases ("you know", "sort of").
      var matchedPhrase = false;
      for (final phrase in fillerPhrases) {
        if (phrase == 'i mean') continue; // handled as a self-correction
        final parts = phrase.split(' ');
        if (i + parts.length > out.length) continue;
        var ok = true;
        for (var k = 0; k < parts.length; k++) {
          if (norm[i + k] != parts[k]) {
            ok = false;
            break;
          }
        }
        // "kind of"/"sort of" before a noun is often real meaning; only
        // count them at a phrase boundary or right before another filler.
        if (ok && (phrase == 'kind of' || phrase == 'sort of')) {
          final next = i + parts.length < norm.length ? norm[i + parts.length] : '';
          ok = atBoundary(i) || hardFillers.contains(next) || next == 'like';
        }
        if (ok) {
          for (var k = 0; k < parts.length; k++) {
            out[i + k] = out[i + k].copyWith(tag: WordTag.filler);
          }
          markers.add(SpeechMarker(
            type: MarkerType.filler,
            atMs: words[i].startMs,
            durationMs: words[i + parts.length - 1].endMs - words[i].startMs,
            label: '"$phrase"',
          ));
          i += parts.length;
          matchedPhrase = true;
          break;
        }
      }
      if (matchedPhrase) continue;

      final w = norm[i];
      var isFiller = hardFillers.contains(w);
      if (!isFiller && softFillers.contains(w)) {
        if (_alwaysSoft.contains(w)) {
          isFiller = true;
        } else if (w == 'like') {
          final prev = i > 0 ? norm[i - 1] : '';
          final next = i + 1 < norm.length ? norm[i + 1] : '';
          final next2 = i + 2 < norm.length ? '$next ${norm[i + 2]}' : next;
          // "like, you know" / "like, um": another filler right after.
          final fillerFollows = hardFillers.contains(next) || fillerPhrases.contains(next2);
          isFiller = (atBoundary(i) || _likeBefore.contains(prev)) &&
              (fillerFollows || !_likeNotBefore.contains(next));
        } else if (_openerSoft.contains(w)) {
          isFiller = atBoundary(i) && i + 1 < norm.length;
        }
        // Other soft words ("just", "really") carry meaning too often to flag.
      }
      if (isFiller) {
        out[i] = out[i].copyWith(tag: WordTag.filler);
        markers.add(SpeechMarker(
          type: MarkerType.filler,
          atMs: words[i].startMs,
          durationMs: words[i].endMs - words[i].startMs,
          label: '"$w"',
        ));
      }
      i++;
    }
    return (words: out, markers: markers);
  }

  /// Finds restarts: repeated words or phrases and self-correction cues.
  static ({List<TranscriptWord> words, List<SpeechMarker> markers}) backtracks(
    List<TranscriptWord> words,
  ) {
    final out = [...words];
    final markers = <SpeechMarker>[];
    final norm = [for (final w in words) normalizeWord(w.text)];
    final lastMarkerAt = <int>[];

    void mark(int at, int len, String label, String detail) {
      // Avoid stacking markers on the same moment.
      if (lastMarkerAt.isNotEmpty && words[at].startMs - lastMarkerAt.last < 600) return;
      for (var k = 0; k < len && at + k < out.length; k++) {
        if (out[at + k].tag == WordTag.none) {
          out[at + k] = out[at + k].copyWith(tag: WordTag.repeat);
        }
      }
      lastMarkerAt.add(words[at].startMs);
      markers.add(SpeechMarker(
        type: MarkerType.backtrack,
        atMs: words[at].startMs,
        durationMs: words[(at + len - 1).clamp(0, words.length - 1)].endMs - words[at].startMs,
        label: label,
        detail: detail,
      ));
    }

    String context(int i) {
      final start = (i - 4).clamp(0, words.length);
      return words.sublist(start, i).map((w) => w.text).join(' ');
    }

    for (var i = 0; i < norm.length; i++) {
      if (words[i].tag == WordTag.filler) continue;

      // Self-correction cue phrases.
      var cued = false;
      for (final cue in selfCorrectionCues) {
        final parts = cue.split(' ');
        if (i + parts.length > norm.length) continue;
        var ok = true;
        for (var k = 0; k < parts.length; k++) {
          if (norm[i + k] != parts[k]) {
            ok = false;
            break;
          }
        }
        if (ok) {
          mark(i, parts.length, '"$cue"', context(i));
          cued = true;
          break;
        }
      }
      if (cued) continue;

      // Two-word repeat: "we need we need".
      if (i >= 2 &&
          i + 1 < norm.length &&
          norm[i] == norm[i - 2] &&
          norm[i + 1] == norm[i - 1] &&
          norm[i].isNotEmpty) {
        mark(i, 2, 'Repeated "${norm[i]} ${norm[i + 1]}"', context(i - 2));
        continue;
      }

      // Single-word stutter: "the the".
      if (i >= 1 && norm[i] == norm[i - 1] && norm[i] != 'very' && norm[i] != 'no') {
        mark(i, 1, 'Repeated "${norm[i]}"', context(i - 1));
      }
    }
    return (words: out, markers: markers);
  }

  /// Words the recogniser was unsure about: a sign they came out unclear.
  static ({List<TranscriptWord> words, List<SpeechMarker> markers}) mumbles(
    List<TranscriptWord> words, {
    double threshold = 0.6,
  }) {
    final out = [...words];
    final markers = <SpeechMarker>[];
    for (var i = 0; i < out.length; i++) {
      final w = out[i];
      if (w.tag != WordTag.none || w.confidence >= threshold) continue;
      if (normalizeWord(w.text).length < 3) continue;
      out[i] = w.copyWith(tag: WordTag.mumbled);
      markers.add(SpeechMarker(
        type: MarkerType.mumble,
        atMs: w.startMs,
        durationMs: w.endMs - w.startMs,
        label: '"${normalizeWord(w.text)}"',
      ));
    }
    return (words: out, markers: markers);
  }

  /// Stretches spoken much faster than [limitWpm] (4-second windows).
  static ({List<TranscriptWord> words, List<SpeechMarker> markers}) rushed(
    List<TranscriptWord> words, {
    int limitWpm = rushedWpm,
  }) {
    final out = [...words];
    final content = [
      for (var i = 0; i < words.length; i++)
        if (words[i].tag != WordTag.filler) i,
    ];
    if (content.length < 8) return (words: out, markers: const []);

    const windowMs = 4000;
    final spans = <(int, int)>[];
    var lo = 0;
    for (var hi = 0; hi < content.length; hi++) {
      final hiStart = words[content[hi]].startMs;
      while (words[content[lo]].startMs < hiStart - windowMs) {
        lo++;
      }
      final count = hi - lo + 1;
      final spanMs = words[content[hi]].endMs - words[content[lo]].startMs;
      if (count >= 8 && spanMs > 1500) {
        final wpm = count / (spanMs / 60000);
        if (wpm > limitWpm) spans.add((content[lo], content[hi]));
      }
    }
    if (spans.isEmpty) return (words: out, markers: const []);

    // Merge overlapping windows.
    final merged = <(int, int)>[];
    for (final s in spans) {
      if (merged.isNotEmpty && s.$1 <= merged.last.$2 + 1) {
        merged[merged.length - 1] = (merged.last.$1, s.$2 > merged.last.$2 ? s.$2 : merged.last.$2);
      } else {
        merged.add(s);
      }
    }

    final markers = <SpeechMarker>[];
    for (final (a, b) in merged) {
      for (var k = a; k <= b; k++) {
        if (out[k].tag == WordTag.none) out[k] = out[k].copyWith(tag: WordTag.rushed);
      }
      final ms = words[b].endMs - words[a].startMs;
      final wpm = ((b - a + 1) / (ms / 60000)).round();
      markers.add(SpeechMarker(
        type: MarkerType.rushed,
        atMs: words[a].startMs,
        durationMs: ms,
        label: '$wpm wpm',
        detail: words.sublist(a, (a + 5).clamp(0, b + 1)).map((w) => w.text).join(' '),
      ));
    }
    return (words: out, markers: markers);
  }

  /// A jargon term as a spelling-folded key, word by word.
  static String _termKey(String term) => normalizeWord(term).split(RegExp(r'\s+')).map(spellingKey).join(' ');

  /// [jargonAlternatives] keyed by spelling-folded term.
  static final Map<String, String> _jargonByKey = {
    for (final t in jargonAlternatives.keys) _termKey(t): t,
  };

  /// Jargon a beginner wouldn't know: listed business/tech terms, the
  /// topic's own jargon, and very long uncommon words.
  static ({List<TranscriptWord> words, List<SpeechMarker> markers, List<String> found})
      jargon(List<TranscriptWord> words, {List<String> topicJargon = const []}) {
    final out = [...words];
    final markers = <SpeechMarker>[];
    final found = <String>[];
    // Matched on spelling-folded keys ("data centre" = "data center"),
    // reported in the list's own spelling.
    final topicTerms = {for (final t in topicJargon) _termKey(t): normalizeWord(t)};
    final norm = [for (final w in words) normalizeWord(w.text)];
    final keys = [for (final w in norm) spellingKey(w)];

    String? listed(String key) => _jargonByKey[key] ?? topicTerms[key];

    for (var i = 0; i < norm.length; i++) {
      if (out[i].tag == WordTag.filler) continue;
      final w = norm[i];
      final twoKey = i + 1 < keys.length ? '${keys[i]} ${keys[i + 1]}' : null;
      String? term;
      var len = 1;
      if (twoKey != null && listed(twoKey) != null) {
        term = listed(twoKey);
        len = 2;
      } else if (listed(keys[i]) != null) {
        term = listed(keys[i]);
      } else if (w.length >= 9 &&
          syllableCount(w) >= 5 &&
          !commonLongWords.contains(w) &&
          !stopWords.contains(w)) {
        term = w;
      }
      if (term == null) continue;
      for (var k = 0; k < len; k++) {
        if (out[i + k].tag == WordTag.none) out[i + k] = out[i + k].copyWith(tag: WordTag.jargon);
      }
      if (!found.contains(term)) {
        found.add(term);
        final alt = jargonAlternatives[term];
        markers.add(SpeechMarker(
          type: MarkerType.jargon,
          atMs: words[i].startMs,
          durationMs: words[i + len - 1].endMs - words[i].startMs,
          label: '"$term"',
          detail: alt == null || alt.isEmpty ? null : 'Try "$alt"',
        ));
      }
      i += len - 1;
    }
    return (words: out, markers: markers, found: found);
  }
}
