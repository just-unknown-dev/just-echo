import 'package:audioplayers/audioplayers.dart';
import 'package:web/web.dart' as web;

import 'audio_store.dart';

class PlatformAudioStore implements AudioStore {
  /// Blob URLs created in this tab. They stop working after a reload.
  final Set<String> _live = {};

  @override
  bool get persistsAudio => false;

  @override
  Future<String> newRecordingPath(String key, String extension) async => '$key.$extension';

  @override
  Future<String?> finalize(String? recorderResult) async {
    if (recorderResult == null || recorderResult.isEmpty) return null;
    _live.add(recorderResult);
    return recorderResult;
  }

  @override
  Future<bool> exists(String? ref) async => ref != null && _live.contains(ref);

  @override
  Source sourceFor(String ref) => UrlSource(ref);

  @override
  Future<void> delete(String? ref) async {
    if (ref == null || !_live.remove(ref)) return;
    web.URL.revokeObjectURL(ref);
  }

  @override
  Future<void> deleteAll() async {
    for (final ref in _live) {
      web.URL.revokeObjectURL(ref);
    }
    _live.clear();
  }
}
