// Realistic analysed takes from text, for coaching tests: the words are
// timed like speech, silences marked `|2.5|` become real gaps in the
// loudness envelope, and the real analyzer and rule-based coach run on them.

import 'package:just_echo/data/models/analysis.dart';
import 'package:just_echo/data/models/content.dart';
import 'package:just_echo/data/models/session.dart';
import 'package:just_echo/services/analysis/speech_analyzer.dart';
import 'package:just_echo/services/analysis/transcriber.dart';
import 'package:just_echo/services/coach/rule_based_coach.dart';

const _wordMs = 380;
const _stepMs = 100;

/// Hands the analyzer fixed words, as on-device recognition would.
class FixedTranscriber implements Transcriber {
  FixedTranscriber(this.words);
  final List<TranscriptWord> words;

  @override
  String get engineName => 'Test words';

  @override
  bool get isPreview => false;

  @override
  Future<Transcript> transcribe(TranscriptionRequest request) async =>
      Transcript(words: words, engineName: engineName, isPreview: false);
}

/// What a recording of [text] would give the app: timed words, and a
/// loudness envelope with real gaps where `|seconds|` silences are.
({List<TranscriptWord> words, List<double> levels, int durationMs, int levelIntervalMs}) spoken(String text) {
  final words = <TranscriptWord>[];
  final levels = <double>[];
  var t = 500;
  void fill(int untilMs, bool voiced) {
    while (levels.length * _stepMs < untilMs) {
      final wobble = ((levels.length * 37) % 11) / 100;
      levels.add(voiced ? 0.75 - wobble : 0.05 + wobble / 4);
    }
  }

  fill(t, false);
  for (final token in text.trim().split(RegExp(r'\s+'))) {
    final pause = RegExp(r'^\|([\d.]+)\|$').firstMatch(token);
    if (pause != null) {
      t += (double.parse(pause.group(1)!) * 1000).round();
      fill(t, false);
      continue;
    }
    words.add(TranscriptWord(text: token, startMs: t, endMs: t + _wordMs - 60, confidence: 0.92));
    t += _wordMs;
    fill(t, true);
  }
  t += 600;
  fill(t, false);
  return (words: words, levels: levels, durationMs: t, levelIntervalMs: _stepMs);
}

/// An analysed take of [text], lower case words with `|seconds|` silences.
Future<PracticeSession> analysedTake({
  required PracticeMode mode,
  required String title,
  required String text,
  String? promptText,
  int id = 1,
}) async {
  final take = spoken(text);
  final analysis = await SpeechAnalyzer(transcriber: FixedTranscriber(take.words), coach: const RuleBasedCoach())
      .analyze(AnalysisInput(
        mode: mode,
        durationMs: take.durationMs,
        levels: take.levels,
        levelIntervalMs: take.levelIntervalMs,
        accent: Accent.us,
        seed: 7,
        topicTitle: mode == PracticeMode.eli5 ? title : null,
      ));
  return PracticeSession(
    id: id,
    mode: mode,
    createdAt: DateTime(2026, 11, 28, 9),
    durationMs: take.durationMs,
    title: title,
    accent: Accent.us,
    promptText: promptText ?? title,
    levels: take.levels,
    levelIntervalMs: take.levelIntervalMs,
    analysis: analysis,
  );
}

const vaccinesText = 'so a vaccine is um basically like a practice test for your body |2.4| your body has these um '
    'soldiers called antibodies and they fight the germs |1.2| when you get a vaccine the doctor puts in a weak or '
    'dead version of the germ so the immune response can like learn what it looks like |3.1| and then uh when the '
    'real germ comes your body already knows it and it can fight it really fast so you dont get sick or you get '
    'only a little bit sick |1.0| thats why we get vaccines when we are small';

/// An Explain Like I'm Five take with fillers, freezes and jargon.
Future<PracticeSession> vaccinesTake({int id = 1}) => analysedTake(
  id: id,
  mode: PracticeMode.eli5,
  title: 'How vaccines work',
  text: vaccinesText,
);

/// A Voice Journal take that wanders a little.
Future<PracticeSession> changedMindTake({int id = 2}) => analysedTake(
  id: id,
  mode: PracticeMode.journal,
  title: 'Tell me about a time you changed your mind about something important.',
  text: 'okay so um last year i was really sure that i wanted to do an mba right after my engineering |1.4| like '
      'everyone in my family was saying its the best option and i also thought you know it will give me a good '
      'salary |2.6| but then uh i did an internship at a small startup in pune and i was like |2.2| i was handling '
      'customers and building small features and i realised i actually enjoy building things more than managing '
      '|1.1| so i changed my mind and i decided to work for two three years first and then see if i still want '
      'the mba |1.5| my parents were not happy initially but now they are okay with it',
);
