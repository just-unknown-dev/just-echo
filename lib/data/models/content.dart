/// Static practice content: shadowing drills, ELI5 topics, journal prompts.
library;

/// Target accent for reference audio and stress hints.
enum Accent {
  us('US English', 'en-US'),
  uk('UK English', 'en-GB');

  const Accent(this.label, this.locale);
  final String label;
  final String locale;
}

enum Difficulty {
  easy('Easy'),
  medium('Medium'),
  hard('Hard');

  const Difficulty(this.label);
  final String label;
}

/// A word the learner should pay special attention to in a drill.
class FocusWord {
  const FocusWord(this.word, this.stress, {this.ukStress, this.tip = ''});

  /// The word as it appears in the drill text (case-insensitive match).
  final String word;

  /// Syllable breakdown with the stressed syllable in capitals,
  /// e.g. `spe-SIF-ik-lee`. Used for US English, and for UK when
  /// [ukStress] is null.
  final String stress;

  /// UK-specific breakdown when it differs, e.g. schedule: `SHED-yool`.
  final String? ukStress;

  /// Short articulation tip, e.g. "Don't drop the 'ic' in the middle".
  final String tip;

  String stressFor(Accent accent) =>
      accent == Accent.uk && ukStress != null ? ukStress! : stress;
}

enum DrillKind {
  pronunciation('Pronunciation Echo'),
  pacing('Pacing & Rhythm Echo');

  const DrillKind(this.label);
  final String label;
}

/// A shadowing drill.
///
/// For pacing drills, [text] may contain markup:
/// * `/`  a short pause (a breath),
/// * `//` a long pause (a full stop for effect),
/// * `*word*` a word to emphasise.
class Drill {
  const Drill({
    required this.id,
    required this.kind,
    required this.title,
    required this.category,
    required this.difficulty,
    required this.text,
    required this.focus,
    this.focusWords = const [],
    this.targetWpm = 140,
    this.source,
  });

  final String id;
  final DrillKind kind;
  final String title;
  final String category;
  final Difficulty difficulty;
  final String text;

  /// One-line coaching focus shown before the drill, e.g. "Land every pause".
  final String focus;
  final List<FocusWord> focusWords;

  /// Comfortable target speaking rate for this passage.
  final int targetWpm;

  /// Attribution for real speeches, e.g. "Abraham Lincoln, 1863".
  final String? source;
}

/// A topic for the "Explain It Like I'm Five" drill.
class Eli5Topic {
  const Eli5Topic({
    required this.id,
    required this.title,
    required this.category,
    required this.difficulty,
    required this.analogyHint,
    this.jargon = const [],
  });

  final String id;
  final String title;
  final String category;
  final Difficulty difficulty;

  /// A nudge toward a simple analogy, e.g. "Think of a library card...".
  final String analogyHint;

  /// Terms a beginner wouldn't know, which the speaker should avoid or explain.
  final List<String> jargon;
}

/// A daily unscripted speaking prompt.
class JournalPrompt {
  const JournalPrompt({
    required this.id,
    required this.text,
    required this.category,
    this.nudges = const [],
  });

  final String id;
  final String text;
  final String category;

  /// Follow-up questions shown during recording to keep the speaker going.
  final List<String> nudges;
}

/// Categories of transitional phrases the Recovery Coach suggests.
enum PhraseKind {
  /// Bridging a freeze or blank: "Let me put it another way..."
  bridge,

  /// Restarting cleanly after a false start: "Let me start that again."
  restart,

  /// Buying a second instead of a filler: "That's a good question."
  buyTime,

  /// Moving between points: "Building on that..."
  transition,

  /// Wrapping up: "So the key takeaway is..."
  summarize,

  /// Simplifying jargon: "In plain terms..."
  simplify,

  /// Introducing an example or analogy: "Picture this..."
  example,
}
