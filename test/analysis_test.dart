import 'package:flutter_test/flutter_test.dart';
import 'package:just_echo/data/content/pacing_drills.dart';
import 'package:just_echo/data/content/pronunciation_drills.dart';
import 'package:just_echo/data/models/analysis.dart';
import 'package:just_echo/data/models/content.dart';
import 'package:just_echo/data/models/session.dart';
import 'package:just_echo/services/analysis/detectors.dart';
import 'package:just_echo/services/analysis/key_terms.dart';
import 'package:just_echo/services/analysis/preview_transcriber.dart';
import 'package:just_echo/services/analysis/script_aligner.dart';
import 'package:just_echo/services/analysis/script_markup.dart';
import 'package:just_echo/services/analysis/speech_analyzer.dart';
import 'package:just_echo/services/analysis/text_utils.dart';
import 'package:just_echo/services/analysis/voice_activity.dart';
import 'package:just_echo/services/coach/rule_based_coach.dart';

import 'helpers.dart';

void main() {
  group('VoiceActivityDetector', () {
    test('finds speech segments and classifies a freeze', () {
      final levels = envelope([(0.5, false), (3, true), (0.4, false), (2, true), (2.6, false), (3, true), (0.5, false)]);
      final va = VoiceActivityDetector.detect(levels, 100);
      expect(va.segments.length, 3);
      // The 0.4 s gap is a breath, not a pause; the 2.6 s gap is a freeze.
      final pauses = va.pauses();
      expect(pauses.length, 1);
      expect(pauses.single.durationMs, greaterThanOrEqualTo(VoiceActivityDetector.freezeMs));
      expect(va.speakingMs, closeTo(8000, 400));
    });

    test('silence has no speech', () {
      final va = VoiceActivityDetector.detect(envelope([(5, false)]), 100);
      expect(va.hasSpeech, isFalse);
    });

    test('merges tiny gaps inside words', () {
      final levels = envelope([(1, true), (0.1, false), (1, true)]);
      expect(VoiceActivityDetector.detect(levels, 100).segments.length, 1);
    });
  });

  group('ScriptMarkup', () {
    test('parses pauses and emphasis', () {
      final t = ScriptMarkup.parse('Four score / and *seven* years ago, // our *Liberty*, today');
      expect(t.map((x) => x.text), ['Four', 'score', 'and', 'seven', 'years', 'ago,', 'our', 'Liberty,', 'today']);
      expect(t[1].pauseAfter, PauseMark.short);
      expect(t[5].pauseAfter, PauseMark.long);
      expect(t[3].emphasis, isTrue);
      expect(t[7].emphasis, isTrue);
      expect(ScriptMarkup.plainText('a / *b* // c'), 'a b c');
    });

    test('every bundled drill parses to words', () {
      for (final d in [...pronunciationDrills, ...pacingDrills]) {
        final tokens = ScriptMarkup.parse(d.text);
        expect(tokens, isNotEmpty, reason: d.id);
        expect(tokens.any((t) => t.text.contains('*') || t.text == '/'), isFalse, reason: d.id);
      }
    });
  });

  group('ScriptAligner', () {
    test('marks missed, swapped and unclear words', () {
      final script = 'the quick brown fox jumps over the lazy dog'.split(' ');
      final spoken = [
        ...timedWords('the quick fox'),
        const TranscriptWord(text: 'jumps', startMs: 900, endMs: 1100, confidence: 0.3),
        ...timedWords('over the hazy dog', startMs: 1200),
      ];
      final r = ScriptAligner.align(script, spoken);
      expect(r.length, script.length);
      expect(r[2].match, ScriptMatch.missed); // brown
      expect(r[4].match, ScriptMatch.mumbled); // low confidence
      expect(r[7].match, ScriptMatch.swapped); // short words get no near-miss credit
      expect(r[7].heard, 'hazy');
      expect(ScriptAligner.accuracy(r), inInclusiveRange(60, 90));
    });

    test('a perfect read scores 100', () {
      final script = 'specifically the statistics suggest otherwise'.split(' ');
      final r = ScriptAligner.align(script, timedWords(script.join(' ')));
      expect(r.every((x) => x.match == ScriptMatch.correct), isTrue);
      expect(ScriptAligner.accuracy(r), 100);
    });

    test('a different word counts as swapped', () {
      final r = ScriptAligner.align(['schedule', 'meeting'], timedWords('shedule greeting'));
      expect(r[0].match, ScriptMatch.mumbled); // near miss on a long word
      expect(r[1].match, ScriptMatch.swapped);
      expect(r[1].heard, 'greeting');
    });
  });

  group('Detectors', () {
    test('fillers: hard fillers, phrases and filler "like"', () {
      final words = timedWords('um so I was like you know really tired and it is like a maze uh');
      final r = SpeechDetectors.fillers(words);
      final labels = r.markers.map((m) => m.label).toList();
      expect(labels, containsAll(['"um"', '"like"', '"you know"', '"uh"']));
      // "like a maze" is a comparison, not a filler.
      expect(labels.where((l) => l == '"like"').length, 1);
    });

    test('backtracks: stutters, repeats and self-corrections', () {
      final words = timedWords('we need to to finish this I mean we should finish it soon');
      final r = SpeechDetectors.backtracks(words);
      expect(r.markers.length, greaterThanOrEqualTo(2));
      expect(r.markers.first.type, MarkerType.backtrack);
    });

    test('jargon: listed words and topic terms', () {
      final words = timedWords('we leverage the API to sync data');
      final r = SpeechDetectors.jargon(words, topicJargon: ['API']);
      expect(r.found, containsAll(['leverage', 'api']));
      expect(r.markers.first.detail, isNotNull);
    });

    test('rushed: very fast stretch is flagged', () {
      final words = timedWords(List.filled(30, 'word').join(' '), stepMs: 200); // 300 wpm
      final r = SpeechDetectors.rushed(words);
      expect(r.markers, isNotEmpty);
    });
  });

  group('KeyTermExtractor', () {
    test('picks acronyms and repeated technical terms', () {
      const notes = 'Q3 plan: migrate the CRM to the new data warehouse. The data warehouse '
          'needs an ETL pipeline. ETL jobs run nightly. Stakeholders want dashboards.';
      final terms = KeyTermExtractor.extract(notes);
      expect(terms, isNotEmpty);
      expect(terms.any((t) => t == 'ETL' || t == 'CRM'), isTrue);
      expect(terms.any((t) => t.contains('warehouse')), isTrue);
    });
  });

  group('SpeechAnalyzer (preview engine + rule coach)', () {
    final analyzer = SpeechAnalyzer(transcriber: const PreviewTranscriber(), coach: const RuleBasedCoach());
    final levels = envelope([
      (0.3, false), (6, true), (0.9, false), (8, true), (2.8, false), (10, true), (0.5, false), (6, true), (0.4, false),
    ]);
    final durationMs = levels.length * 100;

    Future<SpeechAnalysis> run(PracticeMode mode, {Drill? drill, int seed = 42}) => analyzer.analyze(AnalysisInput(
      mode: mode,
      durationMs: durationMs,
      levels: levels,
      levelIntervalMs: 100,
      accent: Accent.us,
      seed: seed,
      drill: drill,
      topicTitle: mode == PracticeMode.eli5 ? 'How the internet works' : null,
      topicJargon: const ['protocol', 'packets'],
    ));

    test('journal: transcript, freeze marker, metrics and tips', () async {
      final a = await run(PracticeMode.journal);
      expect(a.isPreview, isTrue);
      expect(a.words, isNotEmpty);
      expect(a.markers.where((m) => m.type == MarkerType.freeze).length, 1);
      expect(a.metrics.wpm, greaterThan(60));
      expect(a.metrics.overallScore, inInclusiveRange(1, 100));
      expect(a.tips, isNotEmpty);
      expect(a.tips.any((t) => t.kind == TipKind.recovery), isTrue);
      expect(a.headline, isNotEmpty);
      // Words stay inside the recording.
      expect(a.words.last.endMs, lessThanOrEqualTo(durationMs));
    });

    test('eli5: finds jargon and adds a structure tip', () async {
      final a = await run(PracticeMode.eli5);
      expect(a.metrics.jargonCount, isNotNull);
      expect(a.tips.any((t) => t.kind == TipKind.structure), isTrue);
    });

    test('pronunciation drill: script comparison and accuracy', () async {
      final drill = pronunciationDrills.first;
      final a = await run(PracticeMode.pronunciation, drill: drill);
      expect(a.script.length, ScriptMarkup.parse(drill.text).length);
      expect(a.metrics.accuracy, inInclusiveRange(40, 100));
    });

    test('pacing drill: counts pause targets', () async {
      final drill = pacingDrills.firstWhere((d) => d.text.contains('/'));
      final a = await run(PracticeMode.pacing, drill: drill);
      expect(a.metrics.pauseTargets, greaterThan(0));
      expect(a.metrics.pauseHits, inInclusiveRange(0, a.metrics.pauseTargets!));
    });

    test('same recording gives the same result', () async {
      final a = await run(PracticeMode.journal, seed: 7);
      final b = await run(PracticeMode.journal, seed: 7);
      expect(a.toJson(), b.toJson());
    });

    test('silent recording asks to check the mic', () async {
      final a = await analyzer.analyze(AnalysisInput(
        mode: PracticeMode.journal,
        durationMs: 5000,
        levels: envelope([(5, false)]),
        levelIntervalMs: 100,
        accent: Accent.us,
        seed: 1,
      ));
      expect(a.words, isEmpty);
      expect(a.metrics.overallScore, 0);
      expect(a.headline.toLowerCase(), contains('microphone'));
    });

    test('analysis and session survive a JSON round trip', () async {
      final a = await run(PracticeMode.eli5);
      final session = PracticeSession(
        id: 3,
        mode: PracticeMode.eli5,
        createdAt: DateTime(2026, 10, 25, 9, 30),
        durationMs: durationMs,
        title: 'How the internet works',
        accent: Accent.uk,
        refId: 'e5-01',
        levels: levels,
        analysis: a,
      );
      final back = PracticeSession.fromColumns(
        id: 3,
        mode: 'eli5',
        createdAtMs: session.createdAt.millisecondsSinceEpoch,
        durationMs: durationMs,
        title: session.title,
        refId: 'e5-01',
        payload: session.encodePayload(),
      );
      expect(back.accent, Accent.uk);
      expect(back.levels.length, levels.length);
      expect(back.levels.first, closeTo(levels.first, 0.01));
      expect(back.analysis!.toJson(), a.toJson());
    });
  });

  test('text utils', () {
    expect(normalizeWord('"Hello,"'), 'hello');
    expect(syllableCount('specifically'), greaterThanOrEqualTo(4));
    expect(syllableCount('the'), 1);
    expect(formatClock(65000), '1:05');
    expect(stableHash('abc'), stableHash('abc'));
  });
}
