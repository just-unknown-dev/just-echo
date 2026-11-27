import '../../../data/models/analysis.dart';
import '../../../data/models/session.dart';
import '../../analysis/text_utils.dart';

/// What the language model is asked, and how its answer becomes tips.
///
/// Smart tips are for free speech (Explain Like I'm Five, Voice Journal),
/// where the words are the speaker's own: a model that reads the transcript
/// can point at a real sentence and show a better way to say it, which the
/// rule-based coach can't. Scripted modes already get word-level feedback,
/// and delivery (fillers, pauses, pace) is measured and coached by rules, so
/// the model sticks to words and ideas.
///
/// It writes exactly two tips: one thing that worked, and one part to say
/// better. A fixed shape suits a small model far better than open-ended
/// advice, and is checked against the transcript before it is shown.
class SmartTipsPrompt {
  /// Shorter takes don't give the model enough to work with.
  static const minWords = 25;

  /// Longer transcripts are cut, to bound the time the model takes.
  static const maxTranscriptWords = 650;

  /// Pauses at least this long are shown in the transcript.
  static const shownPauseMs = 1500;

  static const maxTokens = 480;

  /// Longer quotes are shortened for display.
  static const maxQuoteWords = 18;

  /// Why smart tips can't be written for [s], or null if they can.
  static String? unavailableReason(PracticeSession s) {
    final a = s.analysis;
    if (a == null) return "This take hasn't been analysed.";
    if (s.mode.isScripted) {
      return "Personal tips are written for your own words: Explain Like I'm Five and Voice Journal takes.";
    }
    if (a.isPreview) return 'This take was analysed with sample words, so there is no real transcript to read.';
    if (a.words.where((w) => w.tag != WordTag.filler).length < minWords) {
      return 'This take is too short for personal tips.';
    }
    return null;
  }

  static const system = '''
You are the coach in Just Echo, an app where people practise speaking out loud. You read what someone said in one practice take and give two pieces of coaching that only someone who read it could give.

The app already coaches fillers (um, uh, like, basically), pauses, freezes and speaking speed, so never praise or mention those. Your job is the words and ideas: clear wording, simple words, a helpful example or comparison, a strong start, a clear point, a clean ending.

Rules:
- Talk to the speaker as "you", in plain, warm English. No markdown, no emojis.
- "said" is copied exactly from what they said: a short phrase of 6 to 15 words, never more. Never change or invent it.
- "praise" and "improve" are about two different parts of what they said.
- "title" is a short headline of 3 to 7 words about that part.
- "better" is only the words they could say instead: one or two short sentences, spoken as them (using "I"). Keep their meaning and feelings; change only how it is said. No advice inside it.
- "body" is 2 sentences about that exact part: what you noticed and why it matters to a listener.
- The words come from speech recognition: lower case, no punctuation, sometimes misheard. Never comment on spelling, punctuation or grammar.
- Don't mention numbers, scores, or "the transcript".

An example of the style, for a different take (explaining why the sky is blue):
{"improve": {"kind": "simple words", "said": "the light gets scattered by the molecules in the atmosphere", "better": "The air is full of tiny bits that bounce the blue light all over the sky.", "title": "Swap molecules for tiny bits", "body": "Molecules and atmosphere are words a five-year-old would stop you at. Saying what they do in everyday words keeps the picture clear."}, "praise": {"said": "its like when you shine a torch through a glass of water", "title": "Your torch comparison lands", "body": "A torch and a glass of water are things a child has seen, so the idea feels real straight away. A comparison like this does the explaining for you."}}''';

  /// The request for one take. [s] must pass [unavailableReason].
  static String user(PracticeSession s) {
    final a = s.analysis!;
    final out = StringBuffer();
    final String improve;
    switch (s.mode) {
      case PracticeMode.eli5:
        out
          ..writeln('Practice: Explain Like I\'m Five. They explain "${s.title}" in about a minute, simply enough '
              'for a five-year-old to follow.')
          ..writeln('What matters most here: everyday words and a comparison a child knows.');
        if (a.jargonUsed.isNotEmpty) {
          out.writeln("Words a five-year-old wouldn't know: ${a.jargonUsed.take(6).join(', ')}.");
          improve = "the part a five-year-old would find hardest, most likely one of the words they wouldn't know";
        } else {
          improve = 'the part a five-year-old would find hardest: a big word or a fuzzy idea';
        }
      case PracticeMode.journal:
        out
          ..writeln('Practice: Voice Journal. They talk for a few minutes about this prompt: '
              '"${s.promptText ?? s.title}"')
          ..writeln('What matters most here: a clear story, with what happened, the turning point and what they '
              'took from it.');
        improve = 'the part where the story is hardest to follow: a muddled sentence, a jump, or a point they never '
            'quite say';
      default:
        out.writeln('Practice: ${s.mode.label}: "${s.title}".');
        improve = 'the part that would help a listener most if it were clearer';
    }
    out
      ..writeln()
      ..writeln('What they said ([pause 2.5 s] marks a silence):')
      ..writeln(transcript(a))
      ..writeln()
      ..writeln('Write "improve": $improve, and a better way to say it. Then "praise": one specific thing in a '
          'different part of what they said that works well.');
    return out.toString();
  }

  /// The words as heard, with long silences marked, cut to a bounded length.
  static String transcript(SpeechAnalysis a) {
    final out = StringBuffer();
    final words = a.words;
    final n = words.length < maxTranscriptWords ? words.length : maxTranscriptWords;
    for (var i = 0; i < n; i++) {
      if (i > 0) {
        final gap = words[i].startMs - words[i - 1].endMs;
        out.write(gap >= shownPauseMs ? ' [pause ${formatSeconds(gap)}] ' : ' ');
      }
      out.write(words[i].text);
    }
    if (words.length > n) out.write(' [the rest is cut for length]');
    return out.toString();
  }

  /// The JSON shape the model must answer in for [mode]. Property order is
  /// the order it writes them: the weak spot first (so the praise goes
  /// elsewhere), and in each, the words it picked before what it makes of
  /// them.
  static Map<String, dynamic> schema(PracticeMode mode) => {
    'type': 'object',
    'properties': {
      'improve': {
        'type': 'object',
        'properties': {
          'kind': {
            'type': 'string',
            'enum': [if (mode == PracticeMode.eli5) 'simple words', 'clarity', 'structure'],
          },
          'said': {'type': 'string'},
          'better': {'type': 'string'},
          'title': {'type': 'string'},
          'body': {'type': 'string'},
        },
        'required': ['kind', 'said', 'better', 'title', 'body'],
        'additionalProperties': false,
      },
      'praise': {
        'type': 'object',
        'properties': {
          'said': {'type': 'string'},
          'title': {'type': 'string'},
          'body': {'type': 'string'},
        },
        'required': ['said', 'title', 'body'],
        'additionalProperties': false,
      },
    },
    'required': ['improve', 'praise'],
    'additionalProperties': false,
  };

  /// Turns the model's answer into tips, praise first. Only tips that hold
  /// up are kept: each must quote words that were really said, praise
  /// can't be about fillers or the very words it says to improve, and a
  /// title or body that isn't usable drops the tip.
  static List<CoachTip> parse(Map<String, dynamic> json, SpeechAnalysis a) {
    final improve = _tip(json['improve'], a, praise: false);
    var praise = _tip(json['praise'], a, praise: true);
    if (praise != null && improve != null && praise.atMs == improve.atMs) praise = null;
    return [?praise, ?improve];
  }

  /// Whether [tips] include the part to say better, the one that matters
  /// most; without it, asking again is worth the wait.
  static bool hasImprovement(List<CoachTip> tips) => tips.any((t) => t.kind != TipKind.praise);

  static final _fillerTalk = RegExp(r'''['"‘“](um+|uh+|like|basically|you know|actually|okay)['"’”]''', caseSensitive: false);

  static CoachTip? _tip(Object? raw, SpeechAnalysis a, {required bool praise}) {
    if (raw is! Map) return null;
    final title = _clean(raw['title'], maxChars: 70).replaceAll(RegExp(r'[.:;]+$'), '');
    final body = _clean(raw['body'], maxChars: 600);
    // A one-word title is the model echoing a key ("praise"), not a headline.
    if (title.split(' ').length < 2 || body.length < 20) return null;
    if (praise && _fillerTalk.hasMatch('$title $body')) return null;
    var said = _clean(raw['said'], maxChars: 400);
    final at = said.isEmpty ? null : findQuote(said, a.words);
    // Ungrounded advice is the kind most likely to be made up.
    if (at == null) return null;
    var better = praise ? '' : _clean(raw['better'], maxChars: 300);
    if (_sameWords(better, said)) better = '';
    if (!praise && better.isEmpty) return null;
    final saidWords = said.split(' ');
    if (saidWords.length > maxQuoteWords) said = '${saidWords.take(maxQuoteWords).join(' ')}…';
    return CoachTip(
      kind: praise
          ? TipKind.praise
          : switch (raw['kind']) {
              'simple words' => TipKind.jargon,
              'structure' => TipKind.structure,
              _ => TipKind.clarity,
            },
      title: title,
      body: body,
      quote: said,
      phrases: [if (better.isNotEmpty) better],
      atMs: at,
    );
  }

  /// Trims, strips markdown and wrapping double quotes, and cuts at a word.
  static String _clean(Object? v, {required int maxChars}) {
    if (v is! String) return '';
    var s = v.replaceAll(RegExp(r'[*_#`]+'), '').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (RegExp(r'^["“].*["”]$').hasMatch(s) && s.length > 1) s = s.substring(1, s.length - 1).trim();
    if (s.length > maxChars) {
      final cut = s.lastIndexOf(' ', maxChars - 1);
      s = '${s.substring(0, cut > maxChars ~/ 2 ? cut : maxChars - 1).trimRight()}…';
    }
    return s;
  }

  static List<String> _words(String s) => [
    for (final w in s.split(RegExp(r'\s+')))
      if (normalizeWord(w) case final n when n.isNotEmpty && !_hesitations.contains(n)) spellingKey(n),
  ];

  static bool _sameWords(String x, String y) => _words(x).join(' ') == _words(y).join(' ');

  /// Sounds a quote can leave out without changing what was said.
  static const _hesitations = {'um', 'umm', 'uh', 'uhh', 'erm', 'er', 'ah', 'hmm', 'mm'};

  /// Words a tidied quote often drops ("it's like basically a test").
  static const _softWords = {'like', 'basically', 'actually', 'so', 'just', 'really', 'you', 'know', 'okay', 'right'};

  /// How many of the quote's first words must line up with what was said.
  static const _anchorWords = 6;

  /// Where [quote] starts in [words] (ms), or null if it wasn't said.
  ///
  /// Matching ignores case, punctuation and hesitation sounds, lets either
  /// side skip a few soft words ("like", "basically") or a repeated word,
  /// and needs only the quote's first [_anchorWords] words, so a quote whose
  /// ending the model tidied still counts.
  static int? findQuote(String quote, List<TranscriptWord> words) {
    final q = _words(quote);
    // A word or two ("immune response") is fine when it's the point, but a
    // tiny one ("it") would match anywhere.
    if (q.isEmpty || (q.length < 3 && q.join(' ').length < 4)) return null;
    final heard = <(String, int)>[
      for (final w in words)
        if (normalizeWord(w.text) case final n when n.isNotEmpty && !_hesitations.contains(n)) (spellingKey(n), w.startMs),
    ];
    final need = q.length < _anchorWords ? q.length : _anchorWords;
    for (var start = 0; start < heard.length; start++) {
      if (heard[start].$1 != q.first) continue;
      var i = start, j = 0, skips = 0;
      while (j < need && i < heard.length && skips <= 3) {
        if (heard[i].$1 == q[j]) {
          i++;
          j++;
        } else if (_softWords.contains(heard[i].$1) || (i > 0 && heard[i].$1 == heard[i - 1].$1)) {
          i++;
          skips++;
        } else if (_softWords.contains(q[j])) {
          j++;
          skips++;
        } else {
          break;
        }
      }
      if (j == need) return heard[start].$2;
    }
    return null;
  }
}
