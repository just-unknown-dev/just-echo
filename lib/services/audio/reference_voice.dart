import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import '../../data/models/content.dart';
import '../analysis/text_utils.dart';
import 'voices/neural_tts.dart';
import 'voices/voice_library.dart';
import 'windows_speech.dart';

/// When a word starts in a reading: [ms] from the start, [word] its token index.
typedef WordStart = ({int ms, int word});

/// Part of a reading spoken in one go: its [text], and its tokens
/// [first] (inclusive) to [end] (exclusive).
typedef SpokenPart = ({String text, int first, int end});

/// Plays the reference reading for a shadowing drill.
///
/// Reads in the voice chosen for the accent ([VoiceChoice]): a downloaded
/// voice, one of the device's text-to-speech voices, or automatically. Then
/// a bundled studio clip plays when one exists
/// (`assets/audio/drills/<us|uk|india>/<drill-id>.mp3`), otherwise the
/// device's voice for the accent, or the closest installed one (Indian
/// English falls back to UK, then US).
///
/// Highlights the current word as it goes: from the engine's word events
/// where it sends them, from the playback position for clips, downloaded
/// voices and on Windows, else by estimated timing.
class ReferenceVoice {
  ReferenceVoice();

  /// Whether the device has text-to-speech voices (not on Linux).
  static bool get ttsSupported =>
      kIsWeb || defaultTargetPlatform != TargetPlatform.linux;

  /// Whether a reading in [voice] can be heard here. Downloaded voices work
  /// even where the device has none of its own.
  static bool canSpeak(VoiceChoice voice) => ttsSupported || voice is NeuralVoiceChoice;

  /// Typical TTS speed in words per minute at its "normal" rate.
  static const _ttsNormalWpm = 165;

  /// flutter_tts sends its events to the instance created last, so every
  /// reading shares one, and the reading speaking ([_ttsOwner]) gets them.
  static FlutterTts? _sharedTts;
  static ReferenceVoice? _ttsOwner;

  static FlutterTts get _tts => _sharedTts ??= FlutterTts()
    ..setStartHandler(() => _ttsOwner?._ttsStarted())
    ..setCompletionHandler(() => _ttsOwner?._finished())
    ..setCancelHandler(() => _ttsOwner?._finished())
    ..setErrorHandler((_) => _ttsOwner?._finished())
    ..setProgressHandler((text, start, end, word) => _ttsOwner?._ttsProgress(start));

  /// Plays studio clips, downloaded voices, and the speech on Windows.
  final AudioPlayer _player = AudioPlayer();
  static Set<String>? _assets;

  final speaking = Signal(false);

  /// True while a downloaded voice is still making the next part of the
  /// reading (mostly before the first sentence).
  final preparing = Signal(false);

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

  /// Completes when the part of a downloaded-voice reading playing now ends:
  /// true if it played to the end, false if stopped.
  Completer<bool>? _partEnded;

  /// Speaks [tokens] (display words, markup removed) at about [targetWpm],
  /// in [voice].
  Future<void> play({
    required String drillId,
    required List<String> tokens,
    required String speakable,
    required Accent accent,
    required int targetWpm,
    VoiceChoice voice = const AutoVoice(),
  }) async {
    await stop();
    _active = true;
    final run = _run;
    // A voice someone picked is the one they want to hear; otherwise a
    // studio recording beats the device's voice.
    if (voice is AutoVoice) {
      final clip = await _clipPath(drillId, accent);
      if (run != _run) return;
      if (clip != null) {
        usingClip.value = true;
        voiceFallback.value = null;
        speaking.value = true;
        await _playOnPlayer(AssetSource(clip), run, tokens, targetWpm);
        return;
      }
    }

    usingClip.value = false;
    _tokenOffsets = tokenOffsets(speakable, tokens);
    _gotProgress = false;

    if (voice is NeuralVoiceChoice) {
      voiceFallback.value = null;
      speaking.value = true;
      // Returns once the reading starts, like the other voices, so shadowing
      // can start recording with it.
      final started = Completer<bool>();
      unawaited(_playNeural(voice, run, speakable, tokens, targetWpm, started));
      if (await started.future) return;
      if (run != _run) return;
      // The downloaded voice failed: the device's voice reads instead.
    }
    if (!ttsSupported) {
      _finished();
      return;
    }

    speaking.value = true;
    await _takeTts();
    final device = voice is DeviceVoiceChoice ? voice.voice : null;
    final used = await _chooseVoice(accent, device);
    if (run != _run) return;
    voiceFallback.value = used != null && used != accent ? (asked: accent, used: used) : null;
    final normal = kIsWeb ? 1.0 : 0.5;
    final rate = (normal * targetWpm / _ttsNormalWpm).clamp(normal * 0.5, normal * 1.5);

    if (WindowsSpeech.supported) {
      // flutter_tts adds 0.5 to the rate on Windows: the voice keeps its speed.
      final spoken = await WindowsSpeech.synthesize(
        speakable,
        locale: (used ?? accent).locale,
        rate: rate + 0.5,
        voice: device?.name,
      );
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

  /// Starts making the beginning of a reading in a downloaded [voice], so
  /// that Listen plays at once. Other voices need nothing made ahead.
  ///
  /// The larger voices speak little faster than they can be made on a
  /// computer, and slower than that on a phone, so a few sentences are made:
  /// a whole drill, usually.
  static void prepare({
    required List<String> tokens,
    required String speakable,
    required int targetWpm,
    required VoiceChoice voice,
  }) {
    if (voice is! NeuralVoiceChoice) return;
    for (final part in spokenParts(speakable, tokenOffsets(speakable, tokens)).take(_partsPrepared)) {
      _neuralAudio(voice, part.text, targetWpm).ignore();
    }
  }

  static const _partsPrepared = 3;

  Future<void> stop() async {
    final wasActive = _active;
    _active = false;
    _run++;
    _ticker?.cancel();
    _watch = null;
    final ended = _partEnded;
    _partEnded = null;
    if (ended != null && !ended.isCompleted) ended.complete(false);
    if (speaking.value || wasActive) {
      try {
        if (_onPlayer) {
          await _player.stop();
        } else if (ttsSupported && identical(_ttsOwner, this)) {
          await _tts.stop();
        }
      } catch (_) {}
    }
    await _leavePlayer();
    preparing.value = false;
    speaking.value = false;
    wordIndex.value = -1;
  }

  Future<void> dispose() async {
    await stop();
    if (identical(_ttsOwner, this)) _ttsOwner = null;
    await _player.dispose();
    speaking.dispose();
    preparing.dispose();
    wordIndex.dispose();
    usingClip.dispose();
    voiceFallback.dispose();
  }

  /// The device's own voices that read offline; empty where it can't tell.
  static Future<List<DeviceVoice>> deviceVoices() async {
    if (!ttsSupported) return const [];
    return DeviceVoice.listFrom(await _tts.getVoices);
  }

  /// Makes this reading the one flutter_tts speaks for, stopping any other.
  Future<void> _takeTts() async {
    final previous = _ttsOwner;
    if (previous != null && !identical(previous, this) && previous.speaking.value) {
      await previous.stop();
    }
    _ttsOwner = this;
  }

  void _ttsStarted() {
    // Some engines (web) ignore stop() while speech is still pending and
    // start anyway; cancel it now if the user already stopped.
    if (!_active) {
      _tts.stop();
      return;
    }
    speaking.value = true;
    // Time the estimate from when speech really starts.
    _watch?.reset();
  }

  void _ttsProgress(int start) {
    if (!_active) return;
    _gotProgress = true;
    final i = tokenAtOffset(_tokenOffsets, start);
    if (i >= 0) wordIndex.value = i;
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
    _followPlayer(run, timeline);
  }

  /// Reads in a downloaded voice, a part (about a sentence) at a time,
  /// making the next part while one plays. Completes [started] once the
  /// first part plays (or the reading was stopped first), or with false if
  /// the first part couldn't be made.
  Future<void> _playNeural(
    NeuralVoiceChoice voice,
    int run,
    String speakable,
    List<String> tokens,
    int targetWpm,
    Completer<bool> started,
  ) async {
    final parts = spokenParts(speakable, _tokenOffsets);
    if (parts.isEmpty) {
      started.complete(false);
      return;
    }
    _onPlayer = true;
    Future<NeuralAudio> make(int i) => _neuralAudio(voice, parts[i].text, targetWpm);
    var next = make(0);
    try {
      for (var i = 0; i < parts.length; i++) {
        final NeuralAudio audio;
        preparing.value = true;
        try {
          audio = await next;
        } catch (e) {
          debugPrint('Downloaded voice failed: $e');
          if (run != _run) return;
          preparing.value = false;
          if (i == 0) {
            _onPlayer = false;
            started.complete(false);
            return;
          }
          _finished();
          return;
        }
        if (run != _run) return;
        preparing.value = false;
        if (i + 1 < parts.length) (next = make(i + 1)).ignore();

        final part = parts[i];
        final timeline = [
          // The last part's last word stays lit until this part's voice starts.
          if (i > 0) (ms: 0, word: part.first - 1),
          for (final w in estimatedTimeline(
            tokens.sublist(part.first, part.end),
            (audio.voiceEndMs - audio.voiceStartMs).toDouble(),
          ))
            (ms: w.ms + audio.voiceStartMs, word: w.word + part.first),
        ];
        try {
          final played = _playPart(BytesSource(audio.wav, mimeType: 'audio/wav'), run, timeline);
          if (!started.isCompleted) started.complete(true);
          if (!await played) return;
        } catch (e) {
          debugPrint('Downloaded voice playback failed: $e');
          if (run == _run) _finished();
          return;
        }
        if (run != _run) return;
      }
      _finished();
    } finally {
      if (!started.isCompleted) started.complete(true);
    }
  }

  /// Plays [source] to its end, highlighting by [timeline]. False if stopped
  /// first.
  Future<bool> _playPart(Source source, int run, List<WordStart> timeline) async {
    final ended = _partEnded = Completer<bool>();
    final done = _player.onPlayerComplete.listen((_) {
      if (!ended.isCompleted) ended.complete(true);
    });
    try {
      await _player.play(source);
      if (run != _run) return false;
      _followPlayer(run, timeline);
      return await ended.future;
    } finally {
      _ticker?.cancel();
      await done.cancel();
      if (identical(_partEnded, ended)) _partEnded = null;
    }
  }

  /// Highlights by [timeline] from the player's position.
  void _followPlayer(int run, List<WordStart> timeline) {
    _ticker?.cancel();
    var busy = false;
    _ticker = Timer.periodic(const Duration(milliseconds: 25), (timer) async {
      if (busy) return;
      busy = true;
      try {
        final position = await _player.getCurrentPosition();
        // The player may have moved on to another part meanwhile.
        if (timer.isActive && run == _run && _active && position != null) {
          wordIndex.value = wordAt(timeline, position.inMilliseconds);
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

  /// Switches TTS to [device] if given, else to [accent] or the closest
  /// accent with an installed voice. Returns the accent used, or null if it
  /// can't tell.
  Future<Accent?> _chooseVoice(Accent accent, DeviceVoice? device) async {
    if (device != null) {
      try {
        // Setting the language first clears any voice set before.
        await _tts.setLanguage(device.locale);
        await _tts.setVoice({
          'name': device.name,
          'locale': device.locale,
          'identifier': ?device.identifier,
        });
        return accent;
      } catch (_) {
        // Fall back to the accent's voice.
      }
    }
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
    preparing.value = false;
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

  /// Downloaded-voice audio made recently, newest last; a reading played
  /// twice, or prepared ahead, isn't made again.
  static final _made = <String, Future<NeuralAudio>>{};
  static const _madeKept = 48;

  static Future<NeuralAudio> _neuralAudio(NeuralVoiceChoice voice, String text, int wpm) {
    final key = '${voice.id}|$wpm|$text';
    final hit = _made.remove(key);
    if (hit != null) return _made[key] = hit;
    final made = voice.speak(text, wordsPerMinute: wpm);
    _made[key] = made;
    made.then<void>((_) {}, onError: (Object _) {
      if (identical(_made[key], made)) _made.remove(key);
    });
    while (_made.length > _madeKept) {
      _made.remove(_made.keys.first);
    }
    return made;
  }

  /// [speakable] in parts a downloaded voice speaks one at a time: its
  /// sentences, with long ones split after a comma. [offsets] are where each
  /// token starts in it ([tokenOffsets]).
  @visibleForTesting
  static List<SpokenPart> spokenParts(String speakable, List<int> offsets) {
    final parts = <SpokenPart>[];
    var first = 0;
    for (var i = 0; i < offsets.length; i++) {
      final last = i + 1 == offsets.length;
      final until = last ? speakable.length : offsets[i + 1];
      // The token with what follows it, up to the next token.
      final tail = '${speakable.substring(offsets[i], until)} ';
      final ends = _sentenceEnd.hasMatch(tail) || (i + 1 - first >= _longPart && _clauseEnd.hasMatch(tail));
      if (!last && !ends) continue;
      final text = speakable.substring(offsets[first], until).trim();
      if (text.isNotEmpty) parts.add((text: text, first: first, end: i + 1));
      first = i + 1;
    }
    return parts;
  }

  static final _sentenceEnd = RegExp(r'[.!?…]["”’)\]]*\s');
  static final _clauseEnd = RegExp(r'[,;:]["”’)\]]*\s');

  /// Words in a part before it may end at a comma.
  static const _longPart = 20;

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
