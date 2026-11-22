import 'dart:math';

import '../../data/models/analysis.dart';
import '../../data/models/content.dart';
import '../../data/models/session.dart';
import '../coach/coach_engine.dart';
import 'detectors.dart';
import 'script_aligner.dart';
import 'script_markup.dart';
import 'scoring.dart';
import 'text_utils.dart';
import 'transcriber.dart';
import 'voice_activity.dart';

/// Everything known about a finished recording.
class AnalysisInput {
  const AnalysisInput({
    required this.mode,
    required this.durationMs,
    required this.levels,
    required this.levelIntervalMs,
    required this.accent,
    required this.seed,
    this.audioRef,
    this.drill,
    this.topicTitle,
    this.topicJargon = const [],
  });

  final PracticeMode mode;
  final int durationMs;
  final List<double> levels;
  final int levelIntervalMs;
  final Accent accent;
  final int seed;
  final String? audioRef;
  final Drill? drill;
  final String? topicTitle;
  final List<String> topicJargon;
}

/// Runs the full pipeline: voice activity -> transcript -> detectors ->
/// script comparison -> metrics -> coaching.
class SpeechAnalyzer {
  SpeechAnalyzer({required this.transcriber, required this.coach});

  final Transcriber transcriber;
  final CoachEngine coach;

  /// Window after a scripted pause mark in which a real pause should start.
  static const pauseHitWindowMs = 600;

  Future<SpeechAnalysis> analyze(AnalysisInput input) async {
    final voice = VoiceActivityDetector.detect(input.levels, input.levelIntervalMs);
    final drill = input.drill;
    // Read aloud paragraphs are plain prose: derive pause targets from punctuation.
    final scriptTokens = drill == null
        ? const <ScriptToken>[]
        : ScriptMarkup.parse(drill.kind == DrillKind.reading ? ScriptMarkup.autoPauses(drill.text) : drill.text);
    final scriptWords = [for (final t in scriptTokens) t.text];

    final transcript = await transcriber.transcribe(TranscriptionRequest(
      mode: input.mode,
      voice: voice,
      durationMs: input.durationMs,
      seed: input.seed,
      audioRef: input.audioRef,
      scriptWords: scriptWords,
      focusWords: [for (final f in drill?.focusWords ?? const <FocusWord>[]) f.word],
      topic: input.topicTitle,
    ));
    var words = transcript.words;

    final markers = <SpeechMarker>[];

    final fillers = SpeechDetectors.fillers(words);
    words = fillers.words;
    markers.addAll(fillers.markers);

    final backtracks = SpeechDetectors.backtracks(words);
    words = backtracks.words;
    markers.addAll(backtracks.markers);

    final mumbles = SpeechDetectors.mumbles(words);
    words = mumbles.words;
    // Shadowing reports unclear words through the script view instead.
    if (!input.mode.isScripted) markers.addAll(mumbles.markers);

    final targetWpm = drill?.targetWpm ?? Scoring.defaultTargetWpm(input.mode);
    final rushed = SpeechDetectors.rushed(words, limitWpm: max(SpeechDetectors.rushedWpm, targetWpm + 45));
    words = rushed.words;
    markers.addAll(rushed.markers);

    var jargonFound = const <String>[];
    if (input.mode == PracticeMode.eli5) {
      final j = SpeechDetectors.jargon(words, topicJargon: input.topicJargon);
      words = j.words;
      markers.addAll(j.markers);
      jargonFound = j.found;
    }

    // Pauses and freezes come straight from the recording's loudness.
    var freezeCount = 0, pauseCount = 0, longestPause = 0;
    for (final gap in voice.pauses()) {
      final isFreeze = gap.durationMs >= VoiceActivityDetector.freezeMs;
      if (isFreeze) {
        freezeCount++;
      } else {
        pauseCount++;
      }
      longestPause = max(longestPause, gap.durationMs);
      markers.add(SpeechMarker(
        type: isFreeze ? MarkerType.freeze : MarkerType.pause,
        atMs: gap.startMs,
        durationMs: gap.durationMs,
        label: formatSeconds(gap.durationMs),
        detail: _contextBefore(words, gap.startMs),
      ));
    }

    // Shadowing: compare with the script.
    var script = const <ScriptWordResult>[];
    int? accuracy, pauseHits, pauseTargets;
    if (drill != null && scriptWords.isNotEmpty && words.isNotEmpty) {
      final spoken = words.where((w) => w.tag != WordTag.filler).toList();
      script = ScriptAligner.align(scriptWords, spoken);
      accuracy = ScriptAligner.accuracy(script);
      markers.addAll(_scriptMarkers(script, words));

      if (drill.kind == DrillKind.pacing || drill.kind == DrillKind.reading) {
        // When reading aloud, only full stops count; comma pauses are optional.
        final r = _pauseHits(scriptTokens, script, words, voice, sentenceEndsOnly: drill.kind == DrillKind.reading);
        pauseHits = r.$1;
        pauseTargets = r.$2;
      }
    }

    final contentWords = words.where((w) => w.tag != WordTag.filler).length;
    final wpm = _wpm(words, contentWords);
    final scores = Scoring.compute(
      mode: input.mode,
      wordCount: contentWords,
      durationMs: input.durationMs,
      fillerCount: fillers.markers.length,
      freezeCount: freezeCount,
      backtrackCount: backtracks.markers.length,
      mumbleCount: mumbles.markers.length,
      wpm: wpm,
      targetWpm: targetWpm,
      accuracy: accuracy,
      pauseHitRate: pauseTargets == null || pauseTargets == 0 ? null : pauseHits! / pauseTargets,
      jargonCount: input.mode == PracticeMode.eli5 ? jargonFound.length : null,
    );

    final metrics = SpeechMetrics(
      durationMs: input.durationMs,
      speakingMs: voice.speakingMs,
      wordCount: contentWords,
      wpm: wpm,
      fillerCount: fillers.markers.length,
      pauseCount: pauseCount,
      freezeCount: freezeCount,
      longestPauseMs: longestPause,
      backtrackCount: backtracks.markers.length,
      mumbleCount: mumbles.markers.length,
      clarityScore: scores.clarity,
      flowScore: scores.flow,
      paceScore: scores.pace,
      overallScore: scores.overall,
      accuracy: accuracy,
      pauseHits: pauseHits,
      pauseTargets: pauseTargets,
      jargonCount: input.mode == PracticeMode.eli5 ? jargonFound.length : null,
      targetWpm: targetWpm,
    );

    markers.sort((a, b) => a.atMs.compareTo(b.atMs));
    final draft = SpeechAnalysis(
      engine: transcript.engineName,
      isPreview: transcript.isPreview,
      words: words,
      markers: markers,
      metrics: metrics,
      tips: const [],
      headline: '',
      script: script,
      jargonUsed: jargonFound,
    );

    final coaching = await coach.coach(CoachInput(
      mode: input.mode,
      analysis: draft,
      accent: input.accent,
      seed: input.seed,
      drill: drill,
      topicTitle: input.topicTitle,
      hasSpeech: voice.hasSpeech,
    ));
    return draft.copyWith(tips: coaching.tips, headline: coaching.headline);
  }

  /// Words per minute across the spoken span (first to last word).
  static int _wpm(List<TranscriptWord> words, int contentWords) {
    if (words.length < 2 || contentWords == 0) return 0;
    final spanMs = words.last.endMs - words.first.startMs;
    if (spanMs < 1000) return 0;
    return (contentWords / (spanMs / 60000)).round();
  }

  /// The last few words before [atMs], for "after '...'" coaching.
  static String? _contextBefore(List<TranscriptWord> words, int atMs) {
    final before = words.where((w) => w.endMs <= atMs + 50).toList();
    if (before.isEmpty) return null;
    final start = max(0, before.length - 4);
    return before.sublist(start).map((w) => normalizeWord(w.text)).join(' ');
  }

  static List<SpeechMarker> _scriptMarkers(
    List<ScriptWordResult> script,
    List<TranscriptWord> words,
  ) {
    final out = <SpeechMarker>[];
    int? lastTime;
    for (final s in script) {
      if (s.atMs != null) lastTime = s.atMs;
      switch (s.match) {
        case ScriptMatch.swapped:
          out.add(SpeechMarker(
            type: MarkerType.swapped,
            atMs: s.atMs ?? lastTime ?? 0,
            label: '"${normalizeWord(s.expected)}"',
            detail: s.heard == null ? null : 'Sounded like "${normalizeWord(s.heard!)}"',
          ));
        case ScriptMatch.missed:
          out.add(SpeechMarker(
            type: MarkerType.missed,
            atMs: lastTime ?? (words.isEmpty ? 0 : words.first.startMs),
            label: '"${normalizeWord(s.expected)}"',
            detail: 'Skipped',
          ));
        case ScriptMatch.mumbled:
          out.add(SpeechMarker(
            type: MarkerType.mumble,
            atMs: s.atMs ?? lastTime ?? 0,
            label: '"${normalizeWord(s.expected)}"',
          ));
        case ScriptMatch.correct:
          break;
      }
    }
    return out;
  }

  /// Counts scripted pause marks that the speaker actually paused on.
  static (int, int) _pauseHits(
    List<ScriptToken> tokens,
    List<ScriptWordResult> script,
    List<TranscriptWord> words,
    VoiceActivity voice, {
    bool sentenceEndsOnly = false,
  }) {
    var hits = 0, targets = 0;
    final byStart = {for (final w in words) w.startMs: w};
    // Skip the final token: stopping at the end is not a pause.
    for (var i = 0; i < tokens.length - 1 && i < script.length; i++) {
      if (tokens[i].pauseAfter == PauseMark.none) continue;
      if (sentenceEndsOnly && tokens[i].pauseAfter != PauseMark.long) continue;
      targets++;
      final at = script[i].atMs;
      if (at == null) continue;
      final end = byStart[at]?.endMs ?? at;
      final minGap = sentenceEndsOnly
          ? 300
          : (tokens[i].pauseAfter == PauseMark.long ? 450 : VoiceActivityDetector.mergeGapMs);
      final hit = voice.gaps.any((g) =>
          g.durationMs >= minGap &&
          g.startMs >= end - 250 &&
          g.startMs <= end + pauseHitWindowMs);
      if (hit) hits++;
    }
    return (hits, targets);
  }
}
