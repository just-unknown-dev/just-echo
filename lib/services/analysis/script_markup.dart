/// Parses drill text markup: ` / ` short pause, ` // ` long pause,
/// `*word*` emphasis.
library;

enum PauseMark { none, short, long }

class ScriptToken {
  const ScriptToken(this.text, {this.emphasis = false, this.pauseAfter = PauseMark.none});

  /// The word with its punctuation, without markup.
  final String text;
  final bool emphasis;
  final PauseMark pauseAfter;
}

class ScriptMarkup {
  static List<ScriptToken> parse(String text) {
    final tokens = <ScriptToken>[];
    for (final raw in text.split(RegExp(r'\s+'))) {
      if (raw.isEmpty) continue;
      if (raw == '//' || raw == '/') {
        if (tokens.isEmpty) continue;
        final last = tokens.removeLast();
        final mark = raw == '//' ? PauseMark.long : PauseMark.short;
        // Keep the stronger pause if two marks follow one word.
        final keep = last.pauseAfter == PauseMark.long ? PauseMark.long : mark;
        tokens.add(ScriptToken(last.text, emphasis: last.emphasis, pauseAfter: keep));
        continue;
      }
      var word = raw;
      var pause = PauseMark.none;
      if (word.endsWith('//')) {
        pause = PauseMark.long;
        word = word.substring(0, word.length - 2);
      } else if (word.endsWith('/')) {
        pause = PauseMark.short;
        word = word.substring(0, word.length - 1);
      }
      final emphasis = word.contains('*');
      word = word.replaceAll('*', '');
      if (word.isEmpty) continue;
      tokens.add(ScriptToken(word, emphasis: emphasis, pauseAfter: pause));
    }
    return tokens;
  }

  /// Adds pause marks to plain prose from its punctuation: a long pause
  /// after each sentence, a short one after commas, semicolons, colons and
  /// dashes. Used for Read aloud paragraphs.
  static String autoPauses(String plain) {
    final words = plain.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final out = <String>[];
    for (var i = 0; i < words.length; i++) {
      final w = words[i];
      out.add(w);
      if (i == words.length - 1) break;
      if (RegExp(r'[.!?]["\u201D\u2019)\]]*$').hasMatch(w)) {
        out.add('//');
      } else if (RegExp(r'[,;:\u2014\u2013]["\u201D\u2019)\]]*$').hasMatch(w)) {
        out.add('/');
      }
    }
    return out.join(' ');
  }

  /// Text with markup removed, for display or text-to-speech.
  static String plainText(String text) =>
      parse(text).map((t) => t.text).join(' ');

  /// Text for text-to-speech, with long pauses turned into sentence breaks.
  static String speakableText(String text) {
    final buf = StringBuffer();
    for (final t in parse(text)) {
      buf.write(t.text);
      if (t.pauseAfter == PauseMark.long && !RegExp(r'[.!?;:]$').hasMatch(t.text)) {
        buf.write('.');
      } else if (t.pauseAfter == PauseMark.short && !RegExp(r'[.,!?;:]$').hasMatch(t.text)) {
        buf.write(',');
      }
      buf.write(' ');
    }
    return buf.toString().trim();
  }
}
