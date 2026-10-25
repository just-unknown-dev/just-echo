import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import '../../data/models/content.dart';
import '../analysis/text_utils.dart';

/// Plays the reference reading for a shadowing drill.
///
/// Uses a bundled studio clip when one exists
/// (`assets/audio/drills/<us|uk>/<drill-id>.mp3`), otherwise the device's
/// text-to-speech voice. Highlights the current word as it goes.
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
      });
      _tts.setCompletionHandler(_finished);
      _tts.setCancelHandler(_finished);
      _tts.setErrorHandler((_) => _finished());
      _tts.setProgressHandler((text, start, end, word) {
        if (!_active) return;
        _gotProgress = true;
        final i = _tokenAtOffset(start);
        if (i >= 0) wordIndex.value = i;
      });
    }
  }

  static bool get ttsSupported =>
      kIsWeb || defaultTargetPlatform != TargetPlatform.linux;

  /// Typical TTS speed in words per minute at its "normal" rate.
  static const _ttsNormalWpm = 165;

  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _clipPlayer = AudioPlayer();
  static Set<String>? _assets;

  final speaking = Signal(false);

  /// Index of the token being spoken, or -1.
  final wordIndex = Signal(-1);

  /// True when the current reading comes from a studio clip.
  final usingClip = Signal(false);

  List<int> _tokenOffsets = [];
  bool _gotProgress = false;

  /// True between play() and stop()/completion.
  bool _active = false;
  Timer? _estimator;
  StreamSubscription<void>? _clipDone;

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
    final clip = await _clipPath(drillId, accent);
    if (clip != null) {
      usingClip.value = true;
      speaking.value = true;
      _clipDone = _clipPlayer.onPlayerComplete.listen((_) => _finished());
      await _clipPlayer.play(AssetSource(clip));
      _startEstimator(tokens, targetWpm);
      return;
    }
    if (!ttsSupported) return;

    usingClip.value = false;
    _buildOffsets(speakable, tokens);
    _gotProgress = false;
    try {
      await _tts.setLanguage(accent.locale);
    } catch (_) {
      // Voice for this accent not installed: the default voice is used.
    }
    final normal = kIsWeb ? 1.0 : 0.5;
    final rate = (normal * targetWpm / _ttsNormalWpm).clamp(normal * 0.5, normal * 1.5);
    await _tts.setSpeechRate(rate);
    await _tts.awaitSpeakCompletion(false);
    speaking.value = true;
    await _tts.speak(speakable);
    _startEstimator(tokens, targetWpm);
  }

  Future<void> stop() async {
    final wasActive = _active;
    _active = false;
    _estimator?.cancel();
    await _clipDone?.cancel();
    _clipDone = null;
    if (speaking.value || wasActive) {
      try {
        if (usingClip.value) {
          await _clipPlayer.stop();
        } else if (ttsSupported) {
          await _tts.stop();
        }
      } catch (_) {}
    }
    speaking.value = false;
    wordIndex.value = -1;
  }

  Future<void> dispose() async {
    await stop();
    await _clipPlayer.dispose();
    speaking.dispose();
    wordIndex.dispose();
    usingClip.dispose();
  }

  void _finished() {
    _active = false;
    _estimator?.cancel();
    speaking.value = false;
    wordIndex.value = -1;
  }

  /// Advances the highlight by estimated timing when the platform doesn't
  /// report word progress (and for studio clips).
  void _startEstimator(List<String> tokens, int wpm) {
    if (tokens.isEmpty) return;
    final weights = [for (final t in tokens) syllableCount(t) + 0.5];
    final total = weights.reduce((a, b) => a + b);
    final totalMs = tokens.length / wpm * 60000;
    final ends = <double>[];
    var acc = 0.0;
    for (final w in weights) {
      acc += w / total * totalMs;
      ends.add(acc);
    }
    final watch = Stopwatch()..start();
    _estimator = Timer.periodic(const Duration(milliseconds: 80), (t) {
      if (!speaking.value) {
        t.cancel();
        return;
      }
      if (_gotProgress) return; // real progress events are driving it
      final ms = watch.elapsedMilliseconds;
      var i = ends.indexWhere((e) => e > ms);
      if (i < 0) i = tokens.length - 1;
      wordIndex.value = i;
    });
  }

  void _buildOffsets(String speakable, List<String> tokens) {
    _tokenOffsets = [];
    var from = 0;
    for (final t in tokens) {
      final i = speakable.indexOf(t, from);
      _tokenOffsets.add(i < 0 ? from : i);
      if (i >= 0) from = i + t.length;
    }
  }

  int _tokenAtOffset(int offset) {
    var idx = -1;
    for (var i = 0; i < _tokenOffsets.length; i++) {
      if (_tokenOffsets[i] <= offset) idx = i;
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
