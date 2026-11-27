import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'model_downloader.dart';
import 'speech_model_manager.dart';
import 'speech_models.dart';

class PlatformModelManager<S extends DownloadableModel> implements ModelManager<S> {
  PlatformModelManager(
    this.spec, {
    required String folder,
    Future<Directory> Function()? baseDir,
    ModelDownloader? downloader,
    this.retryDelay = const Duration(seconds: 2),
  }) : _baseDir = baseDir ?? (() => defaultBaseDir(folder)),
       _downloader = downloader ?? ModelDownloader();

  @override
  final S spec;
  final Future<Directory> Function() _baseDir;
  final ModelDownloader _downloader;

  /// Wait before retrying after a network error (grows with each retry).
  final Duration retryDelay;

  /// Network hiccups retried before a download is reported as failed.
  static const maxRetries = 4;
  static const _marker = 'installed.json';

  @override
  late final status = Signal(ModelStatus(ModelPhase.absent, totalBytes: spec.totalBytes));

  String? _installedDir;
  DownloadCancel? _cancel;
  Future<void>? _running;

  @override
  String? get installedDir => _installedDir;

  /// Where models of one kind live. On Android this is in the app's
  /// `no_backup` folder, so a large, re-downloadable file never goes into
  /// Google Drive backups.
  static Future<Directory> defaultBaseDir(String folder) async {
    final support = await getApplicationSupportDirectory();
    if (Platform.isAndroid) {
      // getApplicationSupportDirectory() is <data>/files; Android excludes
      // <data>/no_backup (Context.getNoBackupFilesDir) from Auto Backup.
      return Directory(p.join(p.dirname(support.path), 'no_backup', folder));
    }
    return Directory(p.join(support.path, folder));
  }

  Future<Directory> _modelDir() async => Directory(p.join((await _baseDir()).path, spec.id));

  @override
  Future<void> refresh() async {
    if (_running != null) return;
    try {
      final dir = await _modelDir();
      // Older model versions are left behind when the spec id changes.
      unawaited(_removeStale(dir.parent));
      if (await _isComplete(dir)) {
        _installedDir = dir.path;
        status.value = ModelStatus(ModelPhase.installed, receivedBytes: spec.totalBytes, totalBytes: spec.totalBytes);
        return;
      }
      _installedDir = null;
      final have = _bytesOnDisk(dir);
      status.value = ModelStatus(have > 0 ? ModelPhase.paused : ModelPhase.absent,
          receivedBytes: have, totalBytes: spec.totalBytes);
    } catch (e) {
      debugPrint('${spec.name}: check failed: $e');
    }
  }

  Future<bool> _isComplete(Directory dir) async {
    final marker = File(p.join(dir.path, _marker));
    if (!marker.existsSync()) return false;
    for (final f in spec.files) {
      final file = File(p.join(dir.path, f.name));
      if (!file.existsSync() || file.lengthSync() != f.bytes) return false;
    }
    return true;
  }

  int _bytesOnDisk(Directory dir) => spec.files.fold(
    0,
    (sum, f) => sum + ModelDownloader.bytesOnDisk(f, File(p.join(dir.path, f.name))),
  );

  Future<void> _removeStale(Directory base) async {
    if (!base.existsSync()) return;
    await for (final e in base.list()) {
      if (e is Directory && p.basename(e.path) != spec.id) {
        try {
          await e.delete(recursive: true);
        } catch (_) {}
      }
    }
  }

  @override
  Future<void> download() => _running ??= _download().whenComplete(() => _running = null);

  Future<void> _download() async {
    final cancel = _cancel = DownloadCancel();
    final dir = await _modelDir();
    await dir.create(recursive: true);
    final total = spec.totalBytes;
    var done = 0;
    status.value = ModelStatus(ModelPhase.downloading, receivedBytes: _bytesOnDisk(dir), totalBytes: total);

    for (final file in spec.files) {
      final dest = File(p.join(dir.path, file.name));
      var retries = 0;
      while (true) {
        try {
          await _downloader.download(
            file,
            dest,
            cancel: cancel,
            onProgress: (bytes) {
              final received = done + bytes;
              final cur = status.value;
              if (cur.phase == ModelPhase.downloading && cur.receivedBytes != received) {
                status.value = ModelStatus(ModelPhase.downloading, receivedBytes: received, totalBytes: total);
              }
            },
          );
          break;
        } on DownloadException catch (e) {
          if (cancel.isCancelled) {
            status.value = ModelStatus(ModelPhase.paused, receivedBytes: _bytesOnDisk(dir), totalBytes: total);
            return;
          }
          if (e.retryable && retries < maxRetries) {
            retries++;
            await Future<void>.delayed(retryDelay * retries);
            if (cancel.isCancelled) {
              status.value = ModelStatus(ModelPhase.paused, receivedBytes: _bytesOnDisk(dir), totalBytes: total);
              return;
            }
            continue;
          }
          _fail(dir, e.message);
          return;
        } on FileSystemException catch (e) {
          debugPrint('${spec.name}: write failed: $e');
          _fail(dir, 'Not enough free space, or storage is unavailable.');
          return;
        } catch (e) {
          debugPrint('${spec.name}: download failed: $e');
          _fail(dir, 'The download stopped unexpectedly.');
          return;
        }
      }
      done += file.bytes;
    }

    await File(p.join(dir.path, _marker)).writeAsString(jsonEncode({
      'id': spec.id,
      'files': {for (final f in spec.files) f.name: f.sha256},
      'installedAt': DateTime.now().toUtc().toIso8601String(),
    }));
    _installedDir = dir.path;
    status.value = ModelStatus(ModelPhase.installed, receivedBytes: total, totalBytes: total);
  }

  void _fail(Directory dir, String message) {
    status.value = ModelStatus(ModelPhase.failed,
        receivedBytes: _bytesOnDisk(dir), totalBytes: spec.totalBytes, error: message);
  }

  @override
  void pause() => _cancel?.cancel();

  @override
  Future<void> remove() async {
    _cancel?.cancel();
    await _running;
    _installedDir = null;
    final dir = await _modelDir();
    if (dir.existsSync()) await dir.delete(recursive: true);
    status.value = ModelStatus(ModelPhase.absent, totalBytes: spec.totalBytes);
  }
}

class PlatformSpeechModelManager extends PlatformModelManager<SpeechModelSpec> implements SpeechModelManager {
  PlatformSpeechModelManager(super.spec, {super.baseDir, super.downloader, super.retryDelay})
    : super(folder: 'speech_models');
}
