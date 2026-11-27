/// Results of analysing one recording: transcript, markers, metrics, tips.
library;

/// A moment worth highlighting on the playback timeline.
enum MarkerType {
  filler('Filler'),
  pause('Pause'),
  freeze('Freeze'),
  backtrack('Backtrack'),
  mumble('Mumbled'),
  rushed('Rushed'),
  missed('Missed word'),
  swapped('Swapped word'),
  jargon('Jargon');

  const MarkerType(this.label);
  final String label;

  /// Moments the Recovery Coach responds to.
  bool get isRecoveryMoment => this == freeze || this == backtrack;
}

/// How a transcript word should be highlighted.
enum WordTag { none, filler, mumbled, jargon, rushed, repeat }

class TranscriptWord {
  const TranscriptWord({
    required this.text,
    required this.startMs,
    required this.endMs,
    this.confidence = 1,
    this.tag = WordTag.none,
  });

  final String text;
  final int startMs;
  final int endMs;

  /// Recogniser confidence, 0..1. Low values suggest the word was unclear.
  final double confidence;
  final WordTag tag;

  TranscriptWord copyWith({WordTag? tag}) => TranscriptWord(
    text: text,
    startMs: startMs,
    endMs: endMs,
    confidence: confidence,
    tag: tag ?? this.tag,
  );

  Map<String, dynamic> toJson() => {
    't': text,
    's': startMs,
    'e': endMs,
    'c': (confidence * 100).round(),
    if (tag != WordTag.none) 'g': tag.name,
  };

  factory TranscriptWord.fromJson(Map<String, dynamic> j) => TranscriptWord(
    text: j['t'] as String,
    startMs: j['s'] as int,
    endMs: j['e'] as int,
    confidence: ((j['c'] as num?) ?? 100) / 100,
    tag: _enumByName(WordTag.values, j['g'] as String?, WordTag.none),
  );
}

class SpeechMarker {
  const SpeechMarker({
    required this.type,
    required this.atMs,
    this.durationMs = 0,
    required this.label,
    this.detail,
  });

  final MarkerType type;
  final int atMs;
  final int durationMs;

  /// Short label, e.g. `"um"` or `"2.4 s pause"`.
  final String label;

  /// Optional extra context, e.g. the words before a freeze.
  final String? detail;

  Map<String, dynamic> toJson() => {
    'y': type.name,
    'a': atMs,
    if (durationMs > 0) 'd': durationMs,
    'l': label,
    if (detail != null) 'x': detail,
  };

  factory SpeechMarker.fromJson(Map<String, dynamic> j) => SpeechMarker(
    type: _enumByName(MarkerType.values, j['y'] as String?, MarkerType.pause),
    atMs: j['a'] as int,
    durationMs: (j['d'] as int?) ?? 0,
    label: j['l'] as String,
    detail: j['x'] as String?,
  );
}

/// Word-level comparison of a drill script with what was said.
enum ScriptMatch { correct, mumbled, swapped, missed }

class ScriptWordResult {
  const ScriptWordResult({
    required this.expected,
    required this.match,
    this.heard,
    this.atMs,
  });

  final String expected;
  final ScriptMatch match;

  /// What was said instead, for swapped words.
  final String? heard;
  final int? atMs;

  Map<String, dynamic> toJson() => {
    'w': expected,
    'm': match.name,
    if (heard != null) 'h': heard,
    if (atMs != null) 'a': atMs,
  };

  factory ScriptWordResult.fromJson(Map<String, dynamic> j) => ScriptWordResult(
    expected: j['w'] as String,
    match: _enumByName(ScriptMatch.values, j['m'] as String?, ScriptMatch.correct),
    heard: j['h'] as String?,
    atMs: j['a'] as int?,
  );
}

class SpeechMetrics {
  const SpeechMetrics({
    required this.durationMs,
    required this.speakingMs,
    required this.wordCount,
    required this.wpm,
    required this.fillerCount,
    required this.pauseCount,
    required this.freezeCount,
    required this.longestPauseMs,
    required this.backtrackCount,
    required this.mumbleCount,
    required this.clarityScore,
    required this.flowScore,
    required this.paceScore,
    required this.overallScore,
    this.accuracy,
    this.pauseHits,
    this.pauseTargets,
    this.jargonCount,
    this.targetWpm,
  });

  final int durationMs;

  /// Time with voice activity.
  final int speakingMs;

  /// Words spoken, excluding fillers.
  final int wordCount;
  final int wpm;
  final int fillerCount;
  final int pauseCount;
  final int freezeCount;
  final int longestPauseMs;
  final int backtrackCount;
  final int mumbleCount;

  /// 0-100 scores.
  final int clarityScore;
  final int flowScore;
  final int paceScore;
  final int overallScore;

  /// Shadowing only: percentage of script words said correctly.
  final int? accuracy;

  /// Pacing drills only: marked pauses that were actually paused on.
  final int? pauseHits;
  final int? pauseTargets;

  /// ELI5 only: distinct jargon terms used.
  final int? jargonCount;
  final int? targetWpm;

  double get fillersPerMinute =>
      durationMs <= 0 ? 0 : fillerCount / (durationMs / 60000);

  Map<String, dynamic> toJson() => {
    'dur': durationMs,
    'spk': speakingMs,
    'wc': wordCount,
    'wpm': wpm,
    'fil': fillerCount,
    'pau': pauseCount,
    'frz': freezeCount,
    'lp': longestPauseMs,
    'bt': backtrackCount,
    'mum': mumbleCount,
    'cla': clarityScore,
    'flo': flowScore,
    'pac': paceScore,
    'ovr': overallScore,
    if (accuracy != null) 'acc': accuracy,
    if (pauseHits != null) 'ph': pauseHits,
    if (pauseTargets != null) 'pt': pauseTargets,
    if (jargonCount != null) 'jar': jargonCount,
    if (targetWpm != null) 'tw': targetWpm,
  };

  factory SpeechMetrics.fromJson(Map<String, dynamic> j) => SpeechMetrics(
    durationMs: j['dur'] as int,
    speakingMs: j['spk'] as int,
    wordCount: j['wc'] as int,
    wpm: j['wpm'] as int,
    fillerCount: j['fil'] as int,
    pauseCount: j['pau'] as int,
    freezeCount: j['frz'] as int,
    longestPauseMs: j['lp'] as int,
    backtrackCount: j['bt'] as int,
    mumbleCount: j['mum'] as int,
    clarityScore: j['cla'] as int,
    flowScore: j['flo'] as int,
    paceScore: j['pac'] as int,
    overallScore: j['ovr'] as int,
    accuracy: j['acc'] as int?,
    pauseHits: j['ph'] as int?,
    pauseTargets: j['pt'] as int?,
    jargonCount: j['jar'] as int?,
    targetWpm: j['tw'] as int?,
  );
}

enum TipKind {
  recovery('Recovery'),
  filler('Fillers'),
  pace('Pace'),
  clarity('Clarity'),
  pronunciation('Pronunciation'),
  jargon('Plain words'),
  structure('Structure'),
  praise('Win');

  const TipKind(this.label);
  final String label;
}

class CoachTip {
  const CoachTip({
    required this.kind,
    required this.title,
    required this.body,
    this.phrases = const [],
    this.atMs,
    this.quote,
  });

  final TipKind kind;
  final String title;
  final String body;

  /// Suggested phrases to try next time.
  final List<String> phrases;

  /// Timeline position this tip refers to, if any.
  final int? atMs;

  /// The speaker's own words this tip is about, from the transcript.
  final String? quote;

  Map<String, dynamic> toJson() => {
    'k': kind.name,
    't': title,
    'b': body,
    if (phrases.isNotEmpty) 'p': phrases,
    if (atMs != null) 'a': atMs,
    if (quote != null) 'q': quote,
  };

  factory CoachTip.fromJson(Map<String, dynamic> j) => CoachTip(
    kind: _enumByName(TipKind.values, j['k'] as String?, TipKind.praise),
    title: j['t'] as String,
    body: j['b'] as String,
    phrases: ((j['p'] as List?) ?? const []).cast<String>(),
    atMs: (j['a'] as num?)?.toInt(),
    quote: j['q'] as String?,
  );
}

class SpeechAnalysis {
  const SpeechAnalysis({
    required this.engine,
    required this.isPreview,
    required this.words,
    required this.markers,
    required this.metrics,
    required this.tips,
    required this.headline,
    this.script = const [],
    this.jargonUsed = const [],
    this.smartTips = const [],
    this.smartTipsBy,
  });

  /// Name of the transcription engine, e.g. "Preview".
  final String engine;

  /// True while transcripts are sample text rather than real recognition.
  final bool isPreview;
  final List<TranscriptWord> words;
  final List<SpeechMarker> markers;
  final SpeechMetrics metrics;
  final List<CoachTip> tips;

  /// One-line summary shown at the top of the results.
  final String headline;
  final List<ScriptWordResult> script;
  final List<String> jargonUsed;

  /// Personal tips an on-device language model wrote after the take (smart
  /// tips). Kept apart from [tips], which the rule-based coach writes during
  /// analysis.
  final List<CoachTip> smartTips;

  /// The model that wrote [smartTips]. Set once smart tips have run for this
  /// take, even if they had nothing to add; null if they never ran.
  final String? smartTipsBy;

  SpeechAnalysis copyWith({
    List<CoachTip>? tips,
    String? headline,
    List<CoachTip>? smartTips,
    String? smartTipsBy,
  }) => SpeechAnalysis(
    engine: engine,
    isPreview: isPreview,
    words: words,
    markers: markers,
    metrics: metrics,
    tips: tips ?? this.tips,
    headline: headline ?? this.headline,
    script: script,
    jargonUsed: jargonUsed,
    smartTips: smartTips ?? this.smartTips,
    smartTipsBy: smartTipsBy ?? this.smartTipsBy,
  );

  Map<String, dynamic> toJson() => {
    'engine': engine,
    'preview': isPreview,
    'words': [for (final w in words) w.toJson()],
    'markers': [for (final m in markers) m.toJson()],
    'metrics': metrics.toJson(),
    'tips': [for (final t in tips) t.toJson()],
    'headline': headline,
    if (script.isNotEmpty) 'script': [for (final s in script) s.toJson()],
    if (jargonUsed.isNotEmpty) 'jargon': jargonUsed,
    if (smartTips.isNotEmpty) 'smart': [for (final t in smartTips) t.toJson()],
    if (smartTipsBy != null) 'smartBy': smartTipsBy,
  };

  factory SpeechAnalysis.fromJson(Map<String, dynamic> j) => SpeechAnalysis(
    engine: j['engine'] as String,
    isPreview: j['preview'] as bool? ?? false,
    words: [
      for (final w in (j['words'] as List? ?? const []))
        TranscriptWord.fromJson((w as Map).cast<String, dynamic>()),
    ],
    markers: [
      for (final m in (j['markers'] as List? ?? const []))
        SpeechMarker.fromJson((m as Map).cast<String, dynamic>()),
    ],
    metrics: SpeechMetrics.fromJson(
      (j['metrics'] as Map).cast<String, dynamic>(),
    ),
    tips: [
      for (final t in (j['tips'] as List? ?? const []))
        CoachTip.fromJson((t as Map).cast<String, dynamic>()),
    ],
    headline: j['headline'] as String? ?? '',
    script: [
      for (final s in (j['script'] as List? ?? const []))
        ScriptWordResult.fromJson((s as Map).cast<String, dynamic>()),
    ],
    jargonUsed: ((j['jargon'] as List?) ?? const []).cast<String>(),
    smartTips: [
      for (final t in (j['smart'] as List? ?? const []))
        CoachTip.fromJson((t as Map).cast<String, dynamic>()),
    ],
    smartTipsBy: j['smartBy'] as String?,
  );
}

T _enumByName<T extends Enum>(List<T> values, String? name, T fallback) {
  if (name == null) return fallback;
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}
