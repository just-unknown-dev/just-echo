import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import '../../data/models/content.dart';
import '../analysis/text_utils.dart';
import 'windows_speech.dart';

/// When a word starts in a reading: [ms] from the start, [word] its token index.
typedef WordStart = ({int ms, int word});

/// Plays the reference reading for a shadowing drill.
///
/// Uses a bundled studio clip when one exists
/// (`assets/audio/drills/<us|uk|india>/<drill-id>.mp3`), otherwise the
/// device's text-to-speech voice for the accent, or the closest installed
/// one (Indian English falls back to UK, then US). Highlights the current
/// word as it goes: from the engine's word events where it sends them, from
/// the playback position for clips and on Windows, else by estimated timing.
class ReferenceVoice {
  ReferenceVoice() {
    if (ttsSupported) {
      _tts.setStartHandler(() {
        // Some engines (web) ignore stop() while speech is still pending and
        // start anyway; cancel it now if the user already stopped.
        if (!_active) {
          _tts.stop();
          return;
        }
        speaking.value = true;
        // Time the estimate from when speech really starts.
        _watch?.reset();
      });
      _tts.setCompletionHandler(_finished);
      _tts.setCancelHandler(_finished);
      _tts.setErrorHandler((_) => _finished());
      _tts.setProgressHandler((text, start, end, word) {
        if (!_active) return;
        _gotProgress = true;
        final i = tokenAtOffset(_tokenOffsets, start);
        if (i >= 0) wordIndex.value = i;
      });
    }
  }

  static bool get ttsSupported =>
      kIsWeb || defaultTargetPlatform != TargetPlatform.linux;

  /// Typical TTS speed in words per minute at its "normal" rate.
  static const _ttsNormalWpm = 165;

  final FlutterTts _tts = FlutterTts();

  /// Plays studio clips, and the speech on Windows.
  final AudioPlayer _player = AudioPlayer();
  static Set<String>? _assets;

  final speaking = Signal(false);

  /// Index of the token being spoken, or -1.
  final wordIndex = Signal(-1);

  /// True when the current reading comes from a studio clip.
  final usingClip = Signal(false);

  /// Set when the last reading used another accent's voice because the one
  /// asked for isn't installed on this device; null otherwise.
  final voiceFallback = Signal<({Accent asked, Accent used})?>(null);

  /// Locales with an installed voice (lowercase, `en-in` style).
  static Future<Set<String>>? _locales;

  List<int> _tokenOffsets = [];
  bool _gotProgress = false;

  /// True between play() and stop()/completion.
  bool _active = false;

  /// Bumped by every stop(), so a reading still being prepared can tell it
  /// was cancelled.
  int _run = 0;

  /// The current reading plays through [_player] rather than flutter_tts.
  bool _onPlayer = false;

  /// Moves the highlight along.
  Timer? _ticker;
  Stopwatch? _watch;
  StreamSubscription<void>? _playerDone;

  /// Speaks [tokens] (display words, markup removed) at about [targetWpm].
  Future<void> play({
    required String drillId,
    required List<String> tokens,
    required String speakable,
    required Accent accent,
    required int targetWpm,
  }) async {
    await stop();
    _active = true;
    final run = _run;
    final clip = await _clipPath(drillId, accent);
    if (run != _run) return;
    if (clip != null) {
      usingClip.value = true;
      voiceFallback.value = null;
      speaking.value = true;
      await _playOnPlayer(AssetSource(clip), run, tokens, targetWpm);
      return;
    }
    if (!ttsSupported) return;

    usingClip.value = false;
    _tokenOffsets = tokenOffsets(speakable, tokens);
    _gotProgress = false;
    speaking.value = true;
    final used = await _chooseVoice(accent);
    if (run != _run) return;
    voiceFallback.value = used != null && used != accent ? (asked: accent, used: used) : null;
    final normal = kIsWeb ? 1.0 : 0.5;
    final rate = (normal * targetWpm / _ttsNormalWpm).clamp(normal * 0.5, normal * 1.5);

    if (WindowsSpeech.supported) {
      // flutter_tts adds 0.5 to the rate on Windows: the voice keeps its speed.
      final spoken = await WindowsSpeech.synthesize(speakable, locale: (used ?? accent).locale, rate: rate + 0.5);
      if (run != _run) return;
      if (spoken != null) {
        try {
          await _playOnPlayer(
            BytesSource(spoken.wav, mimeType: 'audio/wav'),
            run,
            tokens,
            targetWpm,
            timeline: spoken.words.isEmpty ? null : timelineFromCues(_tokenOffsets, spoken.words),
          );
          return;
        } catch (e) {
          debugPrint('Windows speech playback failed: $e');
          await _leavePlayer();
          if (run != _run) return;
        }
      }
    }

    await _tts.setSpeechRate(rate);
    await _tts.awaitSpeakCompletion(false);
    await _tts.speak(speakable);
    _startEstimator(tokens, targetWpm);
  }

  Future<void> stop() async {
    final wasActive = _active;
    _active = false;
    _run++;
    _ticker?.cancel();
    _watch = null;
    if (speaking.value || wasActive) {
      try {
        if (_onPlayer) {
          await _player.stop();
        } else if (ttsSupported) {
          await _tts.stop();
        }
      } catch (_) {}
    }
    await _leavePlayer();
    speaking.value = false;
    wordIndex.value = -1;
  }

  Future<void> dispose() async {
    await stop();
    await _player.dispose();
    speaking.dispose();
    wordIndex.dispose();
    usingClip.dispose();
    voiceFallback.dispose();
  }

  /// Plays [source] and highlights from its playback position, by
  /// [timeline] or, without one, by timing spread over its length.
  Future<void> _playOnPlayer(
    Source source,
    int run,
    List<String> tokens,
    int targetWpm, {
    List<WordStart>? timeline,
  }) async {
    _onPlayer = true;
    _playerDone = _player.onPlayerComplete.listen((_) => _finished());
    await _player.play(source);
    if (run != _run) return;
    if (timeline == null) {
      final ms = (await _player.getDuration())?.inMilliseconds;
      if (run != _run) return;
      timeline = estimatedTimeline(tokens, ms != null && ms > 0 ? ms.toDouble() : _spokenMs(tokens, targetWpm));
    }
    final words = timeline;
    var busy = false;
    _ticker = Timer.periodic(const Duration(milliseconds: 25), (_) async {
      if (busy) return;
      busy = true;
      try {
        final position = await _player.getCurrentPosition();
        if (run == _run && _active && position != null) {
          wordIndex.value = wordAt(words, position.inMilliseconds);
        }
      } catch (_) {
        // Stopped or released meanwhile.
      } finally {
        busy = false;
      }
    });
  }

  Future<void> _leavePlayer() async {
    _onPlayer = false;
    await _playerDone?.cancel();
    _playerDone = null;
  }

  /// Switches TTS to [accent], or the closest accent with an installed
  /// voice. Returns the accent used, or null if it can't tell.
  Future<Accent?> _chooseVoice(Accent accent) async {
    final pick = pickAccent(accent, await _installedLocales(_tts));
    try {
      // setLanguage lets the engine pick its preferred voice for the locale.
      await _tts.setLanguage((pick ?? accent).locale);
    } catch (_) {
      // Not supported here: the default voice is used.
    }
    return pick;
  }

  /// The accent to speak in: [accent] if a voice for it is installed, else
  /// the closest installed one. Null when [installed] (lowercase locales such
  /// as `en-in`) is empty, meaning the device couldn't say.
  @visibleForTesting
  static Accent? pickAccent(Accent accent, Set<String> installed) {
    if (installed.isEmpty) return null;
    return accent.voiceFallbacks.where((a) => installed.contains(a.locale.toLowerCase())).firstOrNull;
  }

  static Future<Set<String>> _installedLocales(FlutterTts tts) async {
    final cached = await (_locales ??= _readLocales(tts));
    // Browsers load their voice list late; ask again next time if empty.
    if (cached.isEmpty) _locales = null;
    return cached;
  }

  static Future<Set<String>> _readLocales(FlutterTts tts) async {
    try {
      final voices = await tts.getVoices;
      return {
        if (voices is List)
          for (final v in voices)
            if (v is Map && v['locale'] != null) v['locale'].toString().replaceAll('_', '-').toLowerCase(),
      };
    } catch (_) {
      return const {};
    }
  }

  void _finished() {
    _active = false;
    _ticker?.cancel();
    speaking.value = false;
    wordIndex.value = -1;
  }

  /// Advances the highlight by estimated timing when the platform doesn't
  /// report word progress.
  void _startEstimator(List<String> tokens, int wpm) {
    if (tokens.isEmpty) return;
    final words = estimatedTimeline(tokens, _spokenMs(tokens, wpm));
    final watch = _watch = Stopwatch()..start();
    _ticker = Timer.periodic(const Duration(milliseconds: 80), (t) {
      if (!speaking.value) {
        t.cancel();
        return;
      }
      if (_gotProgress) return; // real progress events are driving it
      wordIndex.value = wordAt(words, watch.elapsedMilliseconds);
    });
  }

  static double _spokenMs(List<String> tokens, int wpm) => tokens.length / wpm * 60000;

  /// Word starts spread over [totalMs] by syllable count, for readings
  /// without word timings.
  @visibleForTesting
  static List<WordStart> estimatedTimeline(List<String> tokens, double totalMs) {
    final weights = [for (final t in tokens) syllableCount(t) + 0.5];
    final total = weights.fold(0.0, (a, b) => a + b);
    final timeline = <WordStart>[];
    var acc = 0.0;
    for (var i = 0; i < tokens.length; i++) {
      timeline.add((ms: (acc / total * totalMs).round(), word: i));
      acc += weights[i];
    }
    return timeline;
  }

  /// Word starts from the engine's word timings, whose offsets index the
  /// text that was spoken (see [tokenOffsets]).
  @visibleForTesting
  static List<WordStart> timelineFromCues(List<int> offsets, List<({int ms, int offset})> cues) => [
    for (final c in cues)
      if (tokenAtOffset(offsets, c.offset) case final word when word >= 0) (ms: c.ms, word: word),
  ];

  /// The word being spoken [ms] into a reading, or -1 before the first.
  /// [timeline] is in time order.
  @visibleForTesting
  static int wordAt(List<WordStart> timeline, int ms) {
    var word = -1;
    for (final w in timeline) {
      if (w.ms > ms) break;
      word = w.word;
    }
    return word;
  }

  /// Where each of [tokens] starts in [speakable].
  @visibleForTesting
  static List<int> tokenOffsets(String speakable, List<String> tokens) {
    final offsets = <int>[];
    var from = 0;
    for (final t in tokens) {
      final i = speakable.indexOf(t, from);
      offsets.add(i < 0 ? from : i);
      if (i >= 0) from = i + t.length;
    }
    return offsets;
  }

  /// The token at [offset] in the spoken text, or -1 before the first.
  @visibleForTesting
  static int tokenAtOffset(List<int> offsets, int offset) {
    var idx = -1;
    for (var i = 0; i < offsets.length; i++) {
      if (offsets[i] <= offset) idx = i;
    }
    return idx;
  }

  static Future<String?> _clipPath(String drillId, Accent accent) async {
    try {
      _assets ??= (await AssetManifest.loadFromAssetBundle(rootBundle)).listAssets().toSet();
    } catch (_) {
      _assets = const {};
    }
    final path = 'assets/audio/drills/${accent.name}/$drillId.mp3';
    return _assets!.contains(path) ? path.substring('assets/'.length) : null;
  }
}
