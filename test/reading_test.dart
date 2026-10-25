import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_echo/data/content/reading_paragraphs.dart';
import 'package:just_echo/data/content_library.dart';
import 'package:just_echo/data/models/analysis.dart';
import 'package:just_echo/data/models/content.dart';
import 'package:just_echo/data/models/session.dart';
import 'package:just_echo/services/analysis/detectors.dart';
import 'package:just_echo/services/analysis/preview_transcriber.dart';
import 'package:just_echo/services/analysis/script_aligner.dart';
import 'package:just_echo/services/analysis/script_markup.dart';
import 'package:just_echo/services/analysis/speech_analyzer.dart';
import 'package:just_echo/services/analysis/text_utils.dart';
import 'package:just_echo/services/coach/rule_based_coach.dart';

import 'helpers.dart';

void main() {
  group('ScriptMarkup.autoPauses', () {
    test('long pause after sentences, short after commas, none at the end', () {
      final t = ScriptMarkup.parse(ScriptMarkup.autoPauses('Hello there, friend. It rained; we stayed in! Done.'));
      expect(t.map((x) => x.text), ['Hello', 'there,', 'friend.', 'It', 'rained;', 'we', 'stayed', 'in!', 'Done.']);
      expect(t[0].pauseAfter, PauseMark.none);
      expect(t[1].pauseAfter, PauseMark.short);
      expect(t[2].pauseAfter, PauseMark.long);
      expect(t[4].pauseAfter, PauseMark.short);
      expect(t[7].pauseAfter, PauseMark.long);
      expect(t.last.pauseAfter, PauseMark.none);
    });

    test('sees sentence ends through closing quotes and brackets', () {
      final t = ScriptMarkup.parse(ScriptMarkup.autoPauses('She said, "Go." Then (quietly.) we left.'));
      expect(t[1].pauseAfter, PauseMark.short); // said,
      expect(t[2].pauseAfter, PauseMark.long); // "Go."
      expect(t[4].pauseAfter, PauseMark.long); // quietly.)
    });
  });

  group('Read aloud paragraphs', () {
    test('ids are unique and well formed', () {
      final ids = readingParagraphs.map((d) => d.id).toList();
      expect(ids.toSet().length, ids.length);
      for (final id in ids) {
        expect(RegExp(r'^rp-\d{2,3}$').hasMatch(id), isTrue, reason: id);
      }
      expect(readingParagraphs.length, greaterThanOrEqualTo(40));
    });

    test('every paragraph is plain, readable prose', () {
      for (final d in readingParagraphs) {
        expect(d.kind, DrillKind.reading, reason: d.id);
        expect(readingCategories, contains(d.category), reason: d.id);
        expect(d.text.contains('*') || d.text.contains(' / ') || d.text.contains('//'), isFalse, reason: d.id);
        final words = splitWords(d.text).length;
        expect(words, inInclusiveRange(30, 160), reason: '${d.id}: $words words');
        expect(d.targetWpm, inInclusiveRange(110, 170), reason: d.id);
        expect(d.title.trim(), isNotEmpty, reason: d.id);
        expect(d.focus.trim(), isNotEmpty, reason: d.id);
        // Several sentences, so there are full stops to pause on.
        final pauses = ScriptMarkup.parse(ScriptMarkup.autoPauses(d.text)).where((t) => t.pauseAfter == PauseMark.long);
        expect(pauses, isNotEmpty, reason: d.id);
      }
    });

    test('focus words appear in their paragraph', () {
      for (final d in readingParagraphs) {
        final words = splitWords(d.text).map(normalizeWord).toSet();
        for (final f in d.focusWords) {
          expect(words, contains(normalizeWord(f.word)), reason: '${d.id}: ${f.word}');
        }
      }
    });

    test('every category and difficulty has paragraphs', () {
      for (final c in readingCategories) {
        expect(readingParagraphs.any((d) => d.category == c), isTrue, reason: c);
      }
      for (final level in Difficulty.values) {
        expect(readingParagraphs.any((d) => d.difficulty == level), isTrue, reason: level.name);
      }
    });
  });

  group('ContentLibrary.randomParagraph', () {
    test('respects the difficulty filter', () {
      final rnd = Random(1);
      for (var i = 0; i < 30; i++) {
        expect(ContentLibrary.randomParagraph(difficulty: Difficulty.hard, random: rnd).difficulty, Difficulty.hard);
      }
    });

    test('skips paragraphs to avoid, unless nothing else is left', () {
      final easy = readingParagraphs.where((d) => d.difficulty == Difficulty.easy).toList();
      final keep = easy.first;
      final avoid = {for (final d in easy.skip(1)) d.id};
      final rnd = Random(2);
      for (var i = 0; i < 10; i++) {
        expect(ContentLibrary.randomParagraph(difficulty: Difficulty.easy, avoid: avoid, random: rnd).id, keep.id);
      }
      final all = {for (final d in easy) d.id};
      expect(ContentLibrary.randomParagraph(difficulty: Difficulty.easy, avoid: all, random: rnd).difficulty,
          Difficulty.easy);
    });

    test('drill lookup finds paragraphs and the mode maps back', () {
      final d = readingParagraphs.last;
      expect(ContentLibrary.drill(d.id)?.id, d.id);
      expect(PracticeMode.fromDrillKind(d.kind), PracticeMode.reading);
      expect(PracticeMode.reading.isScripted, isTrue);
      expect(PracticeMode.reading.isShadowing, isFalse);
    });
  });

  group('British/Indian vs US spelling', () {
    test('spellingKey folds common pairs and leaves short words alone', () {
      for (final (a, b) in [
        ('colour', 'color'),
        ('organise', 'organize'),
        ('organisation', 'organization'),
        ('centre', 'center'),
        ('analysed', 'analyzed'),
        ('programme', 'program'),
        ('travelled', 'traveled'),
        ('licence', 'license'),
        ('catalogue', 'catalog'),
        ('favourite', 'favorite'),
        ('practise', 'practice'),
      ]) {
        expect(spellingKey(a), spellingKey(b), reason: '$a / $b');
      }
      for (final w in ['four', 'your', 'hour', 'tours', 'rise']) {
        expect(spellingKey(w), w);
      }
      expect(spellingKey('colour'), isNot(spellingKey('collar')));
    });

    test('script check accepts either spelling as correct', () {
      final r = ScriptAligner.align(
        'The colour of the centre stage was organised well'.split(' '),
        timedWords('The color of the center stage was organized well'),
      );
      expect(r.every((w) => w.match == ScriptMatch.correct), isTrue,
          reason: r.where((w) => w.match != ScriptMatch.correct).map((w) => w.expected).join(', '));
    });

    test('jargon is found whichever spelling is heard', () {
      final j = SpeechDetectors.jargon(
        timedWords('we rent space in a data center and it was decentralized'),
        topicJargon: const ['data centre', 'decentralised'],
      );
      // Reported in whichever list spelling matched first.
      final found = j.found.map((t) => t.split(' ').map(spellingKey).join(' ')).toSet();
      expect(found, containsAll(['data ${spellingKey('centre')}', spellingKey('decentralised')]));
    });
  });

  group('Read aloud analysis', () {
    final analyzer = SpeechAnalyzer(transcriber: const PreviewTranscriber(), coach: const RuleBasedCoach());
    // Speech with breaks of different lengths, like someone reading sentence by sentence.
    final levels = envelope([
      (0.3, false), (5, true), (0.6, false), (6, true), (0.7, false), (5, true), (0.5, false), (6, true), (0.6, false),
      (5, true), (0.4, false),
    ]);

    Future<SpeechAnalysis> run(Drill drill) => analyzer.analyze(AnalysisInput(
      mode: PracticeMode.reading,
      durationMs: levels.length * 100,
      levels: levels,
      levelIntervalMs: 100,
      accent: Accent.uk,
      seed: 11,
      drill: drill,
    ));

    test('compares with the paragraph and counts full stops as pause targets', () async {
      final drill = readingParagraphs.firstWhere((d) => d.difficulty == Difficulty.medium);
      final a = await run(drill);
      final tokens = ScriptMarkup.parse(ScriptMarkup.autoPauses(drill.text));
      expect(a.script.length, tokens.length);
      expect(a.metrics.accuracy, inInclusiveRange(40, 100));

      final sentenceEnds = tokens.take(tokens.length - 1).where((t) => t.pauseAfter == PauseMark.long).length;
      expect(a.metrics.pauseTargets, sentenceEnds);
      expect(a.metrics.pauseHits, inInclusiveRange(0, sentenceEnds));
      expect(a.metrics.targetWpm, drill.targetWpm);
      expect(a.metrics.overallScore, inInclusiveRange(1, 100));
      expect(a.headline, isNotEmpty);
      expect(a.tips, isNotEmpty);
    });

    test('reports unclear words through the script, not as loose markers', () async {
      final a = await run(readingParagraphs.first);
      final unclearScript = a.script.where((s) => s.match == ScriptMatch.mumbled).length;
      final mumbleMarkers = a.markers.where((m) => m.type == MarkerType.mumble).length;
      expect(mumbleMarkers, unclearScript);
    });
  });
}
