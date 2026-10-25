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
