import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

/// Plays one recording with position updates. One per results screen.
class PlaybackController {
  PlaybackController() {
    _subs.addAll([
      _player.onPositionChanged.listen((p) => position.value = p),
      _player.onDurationChanged.listen((d) {
        if (d > Duration.zero) duration.value = d;
      }),
      _player.onPlayerStateChanged.listen((s) => playing.value = s == PlayerState.playing),
      _player.onPlayerComplete.listen((_) {
        playing.value = false;
        position.value = duration.value;
        _completed = true;
      }),
    ]);
  }

  final AudioPlayer _player = AudioPlayer();
  final List<StreamSubscription<dynamic>> _subs = [];
  bool _completed = false;

  final position = Signal(Duration.zero);
  final duration = Signal(Duration.zero);
  final playing = Signal(false);
  final ready = Signal(false);
  final speed = Signal(1.0);

  /// Loads [source]. [knownDuration] is used until the player reports one.
  Future<bool> load(Source source, {Duration? knownDuration}) async {
    try {
      if (knownDuration != null) duration.value = knownDuration;
      await _player.setReleaseMode(ReleaseMode.stop);
      await _player.setSource(source);
      ready.value = true;
      return true;
    } catch (e) {
      debugPrint('Could not load audio: $e');
      ready.value = false;
      return false;
    }
  }

  Future<void> play() async {
    if (!ready.value) return;
    if (_completed) {
      _completed = false;
      await _player.seek(Duration.zero);
    }
    await _player.resume();
  }

  Future<void> pause() => _player.pause();

  Future<void> toggle() => playing.value ? pause() : play();

  Future<void> seek(Duration to) async {
    if (!ready.value) return;
    _completed = false;
    final max = duration.value;
    final clamped = to < Duration.zero ? Duration.zero : (max > Duration.zero && to > max ? max : to);
    position.value = clamped;
    await _player.seek(clamped);
  }

  /// Seeks a little before [at] and plays, so the moment has context.
  Future<void> playFrom(Duration at, {Duration lead = const Duration(milliseconds: 1200)}) async {
    await seek(at - lead);
    await play();
  }

  Future<void> setSpeed(double rate) async {
    speed.value = rate;
    try {
      await _player.setPlaybackRate(rate);
    } catch (_) {
      // Not every platform supports changing speed.
    }
  }

  Future<void> stop() async {
    await _player.stop();
    position.value = Duration.zero;
  }

  Future<void> dispose() async {
    for (final s in _subs) {
      await s.cancel();
    }
    await _player.dispose();
    position.dispose();
    duration.dispose();
    playing.dispose();
    ready.dispose();
    speed.dispose();
  }
}
