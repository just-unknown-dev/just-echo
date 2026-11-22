import 'dart:math';

import '../../../data/models/analysis.dart';

/// Raw recogniser output for one stretch of audio.
class RecognizedSegment {
  const RecognizedSegment({
    required this.offsetMs,
    required this.tokens,
    required this.timestamps,
    this.durations = const [],
    this.logProbs = const [],
  });

  /// Where this stretch starts in the recording.
  final int offsetMs;

  /// Sub-word tokens; a leading "▁" (or space) starts a new word.
  final List<String> tokens;

  /// Start of each token, in seconds from [offsetMs].
  final List<double> timestamps;

  /// Length of each token in seconds (TDT models), or empty.
  final List<double> durations;

  /// Log-probability of each token, or empty.
  final List<double> logProbs;

  Map<String, Object> toJson() => {
    'o': offsetMs,
    'k': tokens,
    't': timestamps,
    'd': durations,
    'p': logProbs,
  };

  factory RecognizedSegment.fromJson(Map<String, dynamic> j) => RecognizedSegment(
    offsetMs: j['o'] as int,
    tokens: (j['k'] as List).cast<String>(),
    timestamps: [for (final v in j['t'] as List) (v as num).toDouble()],
    durations: [for (final v in j['d'] as List) (v as num).toDouble()],
    logProbs: [for (final v in j['p'] as List) (v as num).toDouble()],
  );
}

/// Turns recogniser tokens into timed, scored words.
class TokenWords {
  /// When a model gives no token lengths, a word is assumed to last at most
  /// this long after its last token starts.
  static const tailMs = 220;

  /// Shortest word length reported.
  static const minWordMs = 80;

  static final _special = RegExp(r'^<[^>]*>$');
  static final _punctOnly = RegExp(r'''^[\p{P}\p{S}]+$''', unicode: true);
  static final _hasLetter = RegExp(r'[A-Za-z]');

  /// Words from all [segments], in time order. [keep] can drop words, e.g.
  /// ones that belong to a neighbouring chunk.
  ///
  /// [confidenceKnee] calibrates scores: see [calibrate].
  static List<TranscriptWord> fromSegments(
    List<RecognizedSegment> segments, {
    bool Function(int segment, TranscriptWord word)? keep,
    double confidenceKnee = 0.6,
  }) {
    final out = <TranscriptWord>[];
    for (var i = 0; i < segments.length; i++) {
      for (final w in _segmentWords(segments[i], confidenceKnee)) {
        if (keep == null || keep(i, w)) out.add(w);
      }
    }
    out.sort((a, b) => a.startMs.compareTo(b.startMs));
    return _tidyCase(out);
  }

  static List<TranscriptWord> _segmentWords(RecognizedSegment s, double knee) {
    final n = min(s.tokens.length, s.timestamps.length);
    final drafts = <_Draft>[];
    var pendingStart = true;
    for (var i = 0; i < n; i++) {
      final raw = s.tokens[i];
      if (_special.hasMatch(raw.trim())) continue;
      final startsWord = raw.startsWith('▁') || raw.startsWith(' ') || pendingStart;
      final text = raw.replaceAll('▁', ' ').trim();
      if (text.isEmpty) {
        pendingStart = pendingStart || startsWord;
        continue;
      }
      pendingStart = false;
      final atMs = s.offsetMs + (s.timestamps[i] * 1000).round();
      final durMs = i < s.durations.length ? (s.durations[i] * 1000).round() : null;
      final lp = i < s.logProbs.length ? s.logProbs[i] : null;
      // Punctuation never starts a word ("everyone" + "." = "everyone.").
      if (drafts.isNotEmpty && (!startsWord || _punctOnly.hasMatch(text))) {
        drafts.last.add(text, atMs, durMs, lp, isPunct: _punctOnly.hasMatch(text));
      } else if (!_punctOnly.hasMatch(text)) {
        drafts.add(_Draft(text, atMs, durMs, lp));
      }
    }

    final words = <TranscriptWord>[];
    for (var i = 0; i < drafts.length; i++) {
      final d = drafts[i];
      final nextStart = i + 1 < drafts.length ? drafts[i + 1].startMs : null;
      var end = d.lastDurMs != null && d.lastDurMs! > 0
          ? d.lastStartMs + d.lastDurMs!
          : d.lastStartMs + tailMs;
      if (nextStart != null && end > nextStart) end = nextStart;
      if (end < d.startMs + minWordMs) end = d.startMs + minWordMs;
      words.add(TranscriptWord(
        text: d.text.toString(),
        startMs: d.startMs,
        endMs: end,
        confidence: calibrate(wordScore(d.logProbs), knee),
      ));
    }
    return words;
  }

  /// A word's raw score: the probability of its least likely token (1 when
  /// the model gives none). On Indian English test speech this separates
  /// misheard words from correct ones better than the average token does.
  static double wordScore(List<double> logProbs) {
    if (logProbs.isEmpty) return 1;
    return exp(logProbs.reduce(min)).clamp(0.0, 1.0);
  }

  /// Maps a raw score onto the app's confidence scale, where 0.6 is the
  /// "unclear word" line: [knee] becomes 0.6, 0 and 1 stay put, linear in
  /// between.
  static double calibrate(double raw, double knee) {
    if (knee <= 0 || knee >= 1) return raw;
    return raw <= knee ? raw / knee * 0.6 : 0.6 + (raw - knee) / (1 - knee) * 0.4;
  }

  /// All-caps output (e.g. GigaSpeech models) reads better in lower case.
  static List<TranscriptWord> _tidyCase(List<TranscriptWord> words) {
    final lettered = words.where((w) => _hasLetter.hasMatch(w.text)).toList();
    final allCaps = lettered.isNotEmpty && lettered.every((w) => w.text == w.text.toUpperCase());
    if (!allCaps) return words;
    return [
      for (final w in words)
        TranscriptWord(
          text: _lower(w.text),
          startMs: w.startMs,
          endMs: w.endMs,
          confidence: w.confidence,
          tag: w.tag,
        ),
    ];
  }

  static String _lower(String word) {
    final w = word.toLowerCase();
    if (w == 'i') return 'I';
    if (w.startsWith("i'")) return "I${w.substring(1)}";
    return w;
  }
}

class _Draft {
  _Draft(String text, this.startMs, this.lastDurMs, double? lp)
      : text = StringBuffer(text),
        lastStartMs = startMs {
    if (lp != null) logProbs.add(lp);
  }

  final StringBuffer text;
  final int startMs;
  int lastStartMs;
  int? lastDurMs;
  final logProbs = <double>[];

  void add(String piece, int atMs, int? durMs, double? lp, {required bool isPunct}) {
    text.write(piece);
    // Punctuation has no sound of its own: keep the word's timing and score.
    if (isPunct) return;
    lastStartMs = atMs;
    lastDurMs = durMs;
    if (lp != null) logProbs.add(lp);
  }
}
