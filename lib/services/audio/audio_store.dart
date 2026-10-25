import 'package:audioplayers/audioplayers.dart';

import 'audio_store_io.dart' if (dart.library.js_interop) 'audio_store_web.dart'
    as impl;

/// Where recordings live.
///
/// Native: WAV files in the app's documents folder, kept until deleted.
/// Web: blob URLs that last only while the tab is open (browser storage for
/// audio is a later improvement); session history and analysis still persist.
abstract class AudioStore {
  factory AudioStore() = impl.PlatformAudioStore;

  /// True when recordings survive an app restart.
  bool get persistsAudio;

  /// A path to pass to the recorder for a new recording.
  Future<String> newRecordingPath(String key, String extension);

  /// Turns the recorder's result into the reference saved with the session.
  Future<String?> finalize(String? recorderResult);

  /// Whether the audio for [ref] can still be played.
  Future<bool> exists(String? ref);

  /// An audioplayers source for [ref].
  Source sourceFor(String ref);

  Future<void> delete(String? ref);
  Future<void> deleteAll();
}
