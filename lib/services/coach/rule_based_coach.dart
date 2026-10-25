import 'dart:math';

import '../../data/content/coach_phrases.dart';
import '../../data/models/analysis.dart';
import '../../data/models/content.dart';
import '../../data/models/session.dart';
import '../analysis/text_utils.dart';
import 'coach_engine.dart';

/// Coaching from a hand-written library of rules and phrases.
///
/// Spots patterns (freezes, restarts, filler clusters, rushing, unclear or
/// missed words, jargon) and picks matching advice and transitional phrases.
class RuleBasedCoach implements CoachEngine {
  const RuleBasedCoach();

  static const maxRecoveryMoments = 3;

  @override
  String get name => 'Rule-based coach';

  @override
  Future<CoachResult> coach(CoachInput input) async {
    if (!input.hasSpeech || input.analysis.words.isEmpty) {
      return const CoachResult(
        headline: "We couldn't hear any speech. Check your microphone and try again.",
        tips: [
          CoachTip(
            kind: TipKind.clarity,
            title: 'Check your microphone',
            body: 'The recording was almost silent. Make sure the app has microphone '
                'access, hold the device about a hand-width from your mouth, and '
                'speak at your normal volume.',
          ),
        ],
      );
    }

    final rnd = Random(input.seed);
    final a = input.analysis;
    final m = a.metrics;
    final target = m.targetWpm ?? 140;

    List<String> phrases(PhraseKind kind, int n) {
      final pool = [...?coachPhrases[kind]]..shuffle(rnd);
      return pool.take(n).toList();
    }

    final praise = _praise(input);
    final recovery = _recoveryMoments(input, phrases);
    final improvements = <CoachTip>[];

    // Fillers.
    final fpm = _fillerRate(m);
    if (m.fillerCount >= 2 && fpm >= 3) {
      final top = _mostCommon(
        a.markers.where((x) => x.type == MarkerType.filler).map((x) => x.label),
      );
      improvements.add(CoachTip(
        kind: TipKind.filler,
        title: 'Swap $top for a pause',
        body: 'You used ${m.fillerCount} fillers (about ${fpm.toStringAsFixed(1)} a minute), '
            'mostly $top. A one-beat silent pause sounds more confident than a filler. '
            'When you need a moment, try one of these instead.',
        phrases: phrases(PhraseKind.buyTime, 3),
      ));
    }

    // Pace.
    final rushed = a.markers.where((x) => x.type == MarkerType.rushed).toList();
    if (m.wpm > target + 20 || rushed.length >= 2) {
      improvements.add(CoachTip(
        kind: TipKind.pace,
        title: 'Ease off the gas',
        body: '${m.wpm} words a minute is quicker than the ~$target that sounds relaxed'
            '${rushed.isNotEmpty ? ', and ${rushed.length} stretch${rushed.length == 1 ? '' : 'es'} sped up even more' : ''}. '
            'Breathe at commas and let the important words land.',
        atMs: rushed.isEmpty ? null : rushed.first.atMs,
      ));
    } else if (m.wpm > 0 && m.wpm < target - 25) {
      improvements.add(CoachTip(
        kind: TipKind.pace,
        title: 'Keep the momentum',
        body: 'At ${m.wpm} words a minute you sound careful. Aim for about $target: '
            'shorter gaps between phrases, same clarity.',
      ));
    }

    // Shadowing: words to drill.
    if (input.mode.isScripted && a.script.isNotEmpty) {
      final tip = _pronunciationTip(input);
      if (tip != null) improvements.add(tip);
    } else {
      // Free speech: unclear words.
      final unclear = a.markers
          .where((x) => x.type == MarkerType.mumble)
          .map((x) => x.label)
          .toSet()
          .take(4)
          .toList();
      if (unclear.length >= 2) {
        improvements.add(CoachTip(
          kind: TipKind.clarity,
          title: 'Open up on these words',
          body: 'These came out soft or blurred: ${unclear.join(', ')}. Exaggerate the '
              'consonants and open your mouth a little wider. It feels over the top '
              'but sounds crisp.',
          atMs: a.markers.firstWhere((x) => x.type == MarkerType.mumble).atMs,
        ));
      }
    }

    // Pacing drills: pause targets.
    if (input.mode == PracticeMode.pacing && (m.pauseTargets ?? 0) > 0) {
      final hits = m.pauseHits ?? 0;
      final targets = m.pauseTargets!;
      final good = hits / targets >= 0.75;
      improvements.add(CoachTip(
        kind: good ? TipKind.praise : TipKind.pace,
        title: 'Landed $hits of $targets pauses',
        body: good
            ? 'Great control. The pauses give your words weight. Next time, '
                'try lifting your voice on the emphasised words too.'
            : 'The pause marks show where a strong speaker breathes. Hold a full beat '
                'on each long pause so the line before it can sink in.',
      ));
    }

    // Read aloud: did each sentence get a moment before the next?
    if (input.mode == PracticeMode.reading && (m.pauseTargets ?? 0) > 0) {
      final hits = m.pauseHits ?? 0;
      final targets = m.pauseTargets!;
      final good = hits / targets >= 0.6;
      improvements.add(CoachTip(
        kind: good ? TipKind.praise : TipKind.pace,
        title: 'Rested at $hits of $targets full stops',
        body: good
            ? 'Nicely paced. Each sentence had room to land, which makes you easy to follow.'
            : 'Running sentences together makes listeners work harder. Take a short breath at '
                'each full stop, then start the next sentence fresh.',
      ));
    }

    // ELI5: jargon and structure.
    if (input.mode == PracticeMode.eli5) {
      if (a.jargonUsed.isNotEmpty) {
        final list = [
          for (final j in a.markers.where((x) => x.type == MarkerType.jargon).take(4))
            j.detail == null ? j.label : '${j.label} (${j.detail!.toLowerCase()})',
        ];
        improvements.add(CoachTip(
          kind: TipKind.jargon,
          title: 'Plain words win',
          body: 'A five-year-old would stop you at: ${list.join(', ')}. When a big word '
              'slips out, follow it straight away with a simple version.',
          phrases: phrases(PhraseKind.simplify, 2),
          atMs: a.markers.firstWhere((x) => x.type == MarkerType.jargon).atMs,
        ));
      }
      improvements.add(CoachTip(
        kind: TipKind.structure,
        title: 'Try the 3-step shape',
        body: 'What it is in one sentence, then an everyday comparison, then why it '
            'matters. Having the shape in mind makes it easier to recover if you lose '
            'your place.',
        phrases: phrases(PhraseKind.example, 2),
      ));
    }

    // Journal: give it a shape when it wandered.
    if (input.mode == PracticeMode.journal && (m.freezeCount + m.backtrackCount) >= 2) {
      improvements.add(CoachTip(
        kind: TipKind.structure,
        title: 'Give your story a spine',
        body: 'Situation, the moment it turned, what you took from it. A simple arc '
            'keeps you moving forward instead of circling back.',
        phrases: phrases(PhraseKind.transition, 3),
      ));
    }

    final tips = <CoachTip>[
      ?praise,
      ...recovery,
      ...improvements,
    ];
    if (tips.length < 3) {
      tips.add(CoachTip(
        kind: TipKind.structure,
        title: 'Finish strong',
        body: 'End with one clear line that sums up your point, then stop. '
            'A clean ending makes everything before it sound more confident.',
        phrases: phrases(PhraseKind.summarize, 2),
      ));
    }

    return CoachResult(tips: tips, headline: _headline(input, recovery.length));
  }

  // ---------------------------------------------------------------------------

  List<CoachTip> _recoveryMoments(
    CoachInput input,
    List<String> Function(PhraseKind, int) phrases,
  ) {
    final moments = input.analysis.markers.where((x) => x.type.isRecoveryMoment).toList()
      ..sort((x, y) {
        // Freezes first (longest first), then backtracks in time order.
        if (x.type != y.type) return x.type == MarkerType.freeze ? -1 : 1;
        if (x.type == MarkerType.freeze) return y.durationMs.compareTo(x.durationMs);
        return x.atMs.compareTo(y.atMs);
      });
    final chosen = moments.take(maxRecoveryMoments).toList()
      ..sort((x, y) => x.atMs.compareTo(y.atMs));

    return [
      for (final mk in chosen)
        if (mk.type == MarkerType.freeze)
          CoachTip(
            kind: TipKind.recovery,
            title: 'Froze for ${formatSeconds(mk.durationMs)} at ${formatClock(mk.atMs)}',
            body: mk.detail != null && mk.detail!.isNotEmpty
                ? 'After "${mk.detail}", the thought stalled. Instead of going silent, '
                    'bridge with a phrase that buys a second and points forward.'
                : 'The thought stalled here. Instead of going silent, bridge with a '
                    'phrase that buys a second and points forward.',
            phrases: [
              ...phrases(PhraseKind.bridge, 2),
              if (input.mode == PracticeMode.eli5) ...phrases(PhraseKind.example, 1)
              else ...phrases(PhraseKind.transition, 1),
            ],
            atMs: mk.atMs,
          )
        else
          CoachTip(
            kind: TipKind.recovery,
            title: 'Restarted at ${formatClock(mk.atMs)}',
            body: mk.detail != null && mk.detail!.isNotEmpty
                ? 'You circled back around "${mk.detail}". A restart sounds deliberate '
                    'when you pause first, then reset with a short phrase.'
                : 'You circled back here. A restart sounds deliberate when you pause '
                    'first, then reset with a short phrase.',
            phrases: phrases(PhraseKind.restart, 3),
            atMs: mk.atMs,
          ),
    ];
  }

  CoachTip? _pronunciationTip(CoachInput input) {
    final a = input.analysis;
    final problems = a.script
        .where((s) => s.match != ScriptMatch.correct)
        .map((s) => normalizeWord(s.expected))
        .toSet();
    if (problems.isEmpty) return null;

    final hints = <String>[];
    for (final f in input.drill?.focusWords ?? const <FocusWord>[]) {
      if (problems.contains(normalizeWord(f.word))) {
        hints.add('${f.word}: ${f.stressFor(input.accent)}${f.tip.isEmpty ? '' : ' (${f.tip})'}');
      }
    }
    final missed = a.script.where((s) => s.match == ScriptMatch.missed).length;
    final swapped = a.script.where((s) => s.match == ScriptMatch.swapped).length;
    final firstAt = a.script.where((s) => s.atMs != null && s.match != ScriptMatch.correct);

    final parts = <String>[
      if (swapped > 0) '$swapped came out differently',
      if (missed > 0) '$missed got skipped',
    ];
    return CoachTip(
      kind: TipKind.pronunciation,
      title: 'Words to drill',
      body: '${parts.isEmpty ? 'A few words were unclear' : 'Of the script words, ${parts.join(' and ')}'}: '
          '${problems.take(5).join(', ')}. '
          '${hints.isEmpty ? 'Slow down on them and say each syllable fully.' : 'Stress guide - ${hints.take(3).join('; ')}.'}',
      atMs: firstAt.isEmpty ? null : firstAt.first.atMs,
    );
  }

  CoachTip? _praise(CoachInput input) {
    final a = input.analysis;
    final m = a.metrics;
    if (m.accuracy != null && m.accuracy! >= 90) {
      return CoachTip(
        kind: TipKind.praise,
        title: 'Nailed the script',
        body: '${m.accuracy}% of the words came through clearly. That is the muscle memory building.',
      );
    }
    if (m.fillerCount == 0 && m.durationMs >= 15000) {
      return const CoachTip(
        kind: TipKind.praise,
        title: 'Zero fillers',
        body: 'Not a single um or uh. Your pauses did the work instead.',
      );
    }
    final stretch = _longestFillerFreeMs(a);
    if (stretch >= 30000) {
      return CoachTip(
        kind: TipKind.praise,
        title: '${(stretch / 1000).round()} seconds filler-free',
        body: 'Your longest clean stretch. That is the flow to aim for every time.',
      );
    }
    if (m.freezeCount == 0 && m.durationMs >= 30000) {
      return const CoachTip(
        kind: TipKind.praise,
        title: 'No freezes',
        body: 'You kept the thread the whole way through, even when it got tricky.',
      );
    }
    if (m.paceScore >= 90) {
      return CoachTip(
        kind: TipKind.praise,
        title: 'Easy, natural pace',
        body: '${m.wpm} words a minute: right in the comfortable zone for listeners.',
      );
    }
    return null;
  }

  String _headline(CoachInput input, int recoveryCount) {
    final m = input.analysis.metrics;
    final target = m.targetWpm ?? 140;
    final shadowing = input.mode.isShadowing;
    final focus = switch (input.mode) {
      PracticeMode.pronunciation || PracticeMode.reading when (m.accuracy ?? 100) < 85 => 'Polish the tricky words.',
      PracticeMode.reading when (m.pauseTargets ?? 0) > 0 && (m.pauseHits ?? 0) / m.pauseTargets! < 0.5 =>
        'Let each full stop land.',
      PracticeMode.pacing when (m.pauseTargets ?? 0) > 0 && (m.pauseHits ?? 0) / m.pauseTargets! < 0.6 =>
        'Lean into the pauses.',
      _ when shadowing && m.paceScore < 50 =>
        m.wpm < target ? 'Pick up the pace to match the voice.' : 'Slow down to match the voice.',
      PracticeMode.eli5 when (m.jargonCount ?? 0) >= 2 => 'Trade the jargon for plain words.',
      _ when m.freezeCount >= 2 => 'Work on bridging the ${m.freezeCount} freezes.',
      _ when !shadowing && _fillerRate(m) >= 4 => 'Trim the fillers.',
      _ when m.wpm > target + 20 => 'Slow down a touch.',
      _ when m.wpm > 0 && m.wpm < target - 25 => 'Keep the momentum going.',
      _ when recoveryCount > 0 => 'Smooth out the restarts.',
      _ => 'Keep this rhythm going.',
    };
    final s = m.overallScore;
    final weakest = [m.clarityScore, m.flowScore, m.paceScore].reduce(min);
    if (s >= 85 && weakest >= 60) return 'Excellent take: clear, steady and confident. $focus';
    if (s >= 70) return 'Solid take. $focus';
    if (s >= 50) return 'Good start. $focus';
    return 'Every rep counts. $focus';
  }

  /// Fillers per minute, treating very short takes as 30 seconds so one
  /// "um" in a 10-second drill doesn't read as six a minute.
  static double _fillerRate(SpeechMetrics m) =>
      m.fillerCount / max(m.durationMs / 60000, 0.5);

  static int _longestFillerFreeMs(SpeechAnalysis a) {
    if (a.words.isEmpty) return 0;
    var longest = 0;
    var start = a.words.first.startMs;
    for (final w in a.words) {
      if (w.tag == WordTag.filler) {
        longest = max(longest, w.startMs - start);
        start = w.endMs;
      }
    }
    return max(longest, a.words.last.endMs - start);
  }

  static String _mostCommon(Iterable<String> items) {
    final counts = <String, int>{};
    for (final i in items) {
      counts[i] = (counts[i] ?? 0) + 1;
    }
    if (counts.isEmpty) return '"um"';
    return counts.entries.reduce((x, y) => y.value > x.value ? y : x).key;
  }
}
