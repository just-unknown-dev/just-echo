import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'audio_store.dart';

class PlatformAudioStore implements AudioStore {
  Directory? _dir;

  Future<Directory> _recordings() async {
    if (_dir != null) return _dir!;
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'JustEcho', 'recordings'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return _dir = dir;
  }

  @override
  bool get persistsAudio => true;

  @override
  Future<String> newRecordingPath(String key, String extension) async {
    final dir = await _recordings();
    return p.join(dir.path, '$key.$extension');
  }

  @override
  Future<String?> finalize(String? recorderResult) async {
    if (recorderResult == null) return null;
    final f = File(recorderResult);
    return await f.exists() ? f.path : null;
  }

  @override
  Future<bool> exists(String? ref) async => ref != null && File(ref).existsSync();

  @override
  Source sourceFor(String ref) => DeviceFileSource(ref);

  @override
  Future<void> delete(String? ref) async {
    if (ref == null) return;
    final f = File(ref);
    if (await f.exists()) await f.delete();
  }

  @override
  Future<void> deleteAll() async {
    final dir = await _recordings();
    if (await dir.exists()) {
      await for (final e in dir.list()) {
        if (e is File) await e.delete();
      }
    }
  }
}
