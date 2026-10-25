import 'package:just_echo/data/models/analysis.dart';

/// Builds a loudness envelope (100 ms steps) from (seconds, voiced) spans.
List<double> envelope(List<(double, bool)> spans, {double voiced = 0.75, double silent = 0.05}) {
  final out = <double>[];
  var i = 0;
  for (final (seconds, isVoice) in spans) {
    final n = (seconds * 10).round();
    for (var k = 0; k < n; k++) {
      // A little wobble so it looks like real audio.
      final wobble = ((i * 37) % 11) / 100;
      out.add(isVoice ? voiced - wobble : silent + wobble / 4);
      i++;
    }
  }
  return out;
}

/// Timed words, 300 ms apart, from plain text.
List<TranscriptWord> timedWords(String text, {int startMs = 0, int stepMs = 300, double confidence = 0.95}) {
  final words = text.split(' ');
  return [
    for (var i = 0; i < words.length; i++)
      TranscriptWord(
        text: words[i],
        startMs: startMs + i * stepMs,
        endMs: startMs + i * stepMs + stepMs - 40,
        confidence: confidence,
      ),
  ];
}
