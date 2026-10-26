import 'dart:math';

import '../../data/content/preview_text.dart';
import '../../data/models/analysis.dart';
import '../../data/models/session.dart';
import 'text_utils.dart';
import 'transcriber.dart';
import 'voice_activity.dart';

/// Placeholder transcriber used until the on-device speech engine lands.
///
/// It does not recognise speech. It builds a believable transcript (the drill
/// script with a few slips, or a sample passage) and lays those words over
/// the speech stretches detected in the real recording, so timings, pauses
/// and the highlight reel line up with where the user actually spoke.
class PreviewTranscriber implements Transcriber {
  const PreviewTranscriber();

  /// Words per minute of voiced time used to size free-speech transcripts.
  static const _voicedWpm = 165;

  @override
  String get engineName => 'Preview';

  @override
  bool get isPreview => true;

  @override
  Future<Transcript> transcribe(TranscriptionRequest request) async =>
      Transcript(words: words(request), engineName: engineName, isPreview: true);

  /// The sample words for [request].
  List<TranscriptWord> words(TranscriptionRequest request) {
    if (!request.voice.hasSpeech) return const [];
    final rnd = Random(request.seed);
    final tokens = request.mode.isScripted
        ? _shadowingTokens(request, rnd)
        : _freeSpeechTokens(request, rnd);
    return _layout(tokens, request.voice);
  }

  List<_Token> _shadowingTokens(TranscriptionRequest req, Random rnd) {
    final focus = {for (final f in req.focusWords) normalizeWord(f)};
    final out = <_Token>[];
    var stutters = 0;
    for (final word in req.scriptWords) {
      final isFocus = focus.contains(normalizeWord(word));
      final r = rnd.nextDouble();
      final missP = 0.04;
      final swapP = missP + (isFocus ? 0.14 : 0.03);
      final mumbleP = swapP + (isFocus ? 0.16 : 0.05);

      if (out.isNotEmpty && rnd.nextDouble() < 0.025) {
        out.add(_Token(rnd.nextBool() ? 'um' : 'uh', 0.95));
      }
      if (r < missP) continue;
      if (r < swapP && normalizeWord(word).length >= 6) {
        out.add(_Token(_mispronounce(word), 0.7));
      } else if (r < mumbleP) {
        out.add(_Token(word, 0.3 + rnd.nextDouble() * 0.25));
      } else {
        out.add(_Token(word, 0.82 + rnd.nextDouble() * 0.18));
      }
      if (stutters < 2 && rnd.nextDouble() < 0.025) {
        out.add(_Token(word, 0.9));
        stutters++;
      }
    }
    return out;
  }

  List<_Token> _freeSpeechTokens(TranscriptionRequest req, Random rnd) {
    final budget = max(6, (req.voice.speakingMs / 60000 * _voicedWpm).round());
    final words = <String>[];

    if (req.mode == PracticeMode.eli5 && previewEli5Templates.isNotEmpty) {
      final topic = req.topic ?? 'this idea';
      var i = rnd.nextInt(previewEli5Templates.length);
      while (words.length < budget) {
        words.addAll(splitWords(previewEli5Templates[i].replaceAll('{topic}', topic)));
        i = (i + 1) % previewEli5Templates.length;
      }
    } else if (previewJournalPassages.isNotEmpty) {
      var i = rnd.nextInt(previewJournalPassages.length);
      while (words.length < budget) {
        words.addAll(splitWords(previewJournalPassages[i]));
        i = (i + 1) % previewJournalPassages.length;
      }
    }

    final trimmed = words.length > budget ? words.sublist(0, budget) : words;
    return [
      for (final w in trimmed)
        _Token(w, rnd.nextDouble() < 0.05 ? 0.35 + rnd.nextDouble() * 0.2 : 0.8 + rnd.nextDouble() * 0.2),
    ];
  }

  /// Drops two middle letters to imitate a slurred long word.
  static String _mispronounce(String word) {
    final m = RegExp(r"^([^A-Za-z']*)([A-Za-z']+)([^A-Za-z']*)$").firstMatch(word);
    if (m == null) return word;
    final core = m.group(2)!;
    final mid = core.length ~/ 2;
    return '${m.group(1)}${core.substring(0, mid - 1)}${core.substring(mid + 1)}${m.group(3)}';
  }

  /// Spreads tokens over voiced time in proportion to their syllables.
  static List<TranscriptWord> _layout(List<_Token> tokens, VoiceActivity voice) {
    if (tokens.isEmpty) return const [];
    final weights = [for (final t in tokens) syllableCount(t.text) + 0.6];
    final total = weights.reduce((a, b) => a + b);
    final speaking = voice.speakingMs.toDouble();

    // Map a position on the "voiced-only" timeline to real time.
    final segs = voice.segments;
    int toReal(double voicedMs, {required bool isEnd}) {
      var acc = 0.0;
      for (final s in segs) {
        final d = s.durationMs.toDouble();
        if (voicedMs < acc + d || (isEnd && voicedMs <= acc + d)) {
          return (s.startMs + (voicedMs - acc)).round();
        }
        acc += d;
      }
      return segs.last.endMs;
    }

    final out = <TranscriptWord>[];
    var cursor = 0.0;
    for (var i = 0; i < tokens.length; i++) {
      final len = weights[i] / total * speaking;
      final start = toReal(cursor, isEnd: false);
      var end = toReal(cursor + len, isEnd: true);
      // A word never spans a silence: clip it to its own segment.
      final seg = segs.lastWhere((s) => s.startMs <= start, orElse: () => segs.first);
      if (end > seg.endMs) end = seg.endMs;
      if (end <= start) end = start + 80;
      out.add(TranscriptWord(
        text: tokens[i].text,
        startMs: start,
        endMs: max(start + 60, end - 25),
        confidence: tokens[i].confidence,
      ));
      cursor += len;
    }
    return out;
  }
}

class _Token {
  const _Token(this.text, this.confidence);
  final String text;
  final double confidence;
}
