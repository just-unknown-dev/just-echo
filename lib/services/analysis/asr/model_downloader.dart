import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';

import 'speech_models.dart';

/// Thrown when a download stops; [retryable] errors are worth trying again.
class DownloadException implements Exception {
  const DownloadException(this.message, {this.retryable = true});
  final String message;
  final bool retryable;

  @override
  String toString() => 'DownloadException: $message';
}

/// Lets the UI stop a download. A stopped download keeps its partial file,
/// so the next [ModelDownloader.download] resumes where it left off.
class DownloadCancel {
  bool _cancelled = false;
  HttpClientRequest? _active;
  bool get isCancelled => _cancelled;

  void cancel() {
    _cancelled = true;
    _active?.abort();
  }
}

/// Fetches one model file over HTTPS, resuming from `<dest>.part` with a
/// Range request and checking size and SHA-256 before it is used.
class ModelDownloader {
  ModelDownloader({HttpClient Function()? client}) : _newClient = client ?? HttpClient.new;

  final HttpClient Function() _newClient;

  static const _maxRedirects = 8;
  static const _idleTimeout = Duration(seconds: 45);

  /// Bytes already on disk for [file] (complete or partial).
  static int bytesOnDisk(ModelFile file, File dest) {
    if (dest.existsSync()) return dest.lengthSync();
    final part = File('${dest.path}.part');
    return part.existsSync() ? part.lengthSync().clamp(0, file.bytes) : 0;
  }

  /// Downloads [file] to [dest]. [onProgress] gets the bytes held so far.
  Future<void> download(
    ModelFile file,
    File dest, {
    required void Function(int bytes) onProgress,
    DownloadCancel? cancel,
  }) async {
    if (dest.existsSync() && dest.lengthSync() == file.bytes) {
      onProgress(file.bytes);
      return;
    }
    final part = File('${dest.path}.part');
    await part.parent.create(recursive: true);
    var have = part.existsSync() ? part.lengthSync() : 0;
    if (have > file.bytes) {
      await part.delete();
      have = 0;
    }
    onProgress(have);

    if (have < file.bytes) {
      final client = _newClient()..connectionTimeout = const Duration(seconds: 20);
      try {
        // A mirror that's gone (404 etc.) hands over to the next one; the
        // partial file carries on, since every mirror has the same bytes.
        for (var i = 0; i < file.urls.length; i++) {
          try {
            have = await _fetch(client, Uri.parse(file.urls[i]), file, part, have, onProgress, cancel);
            break;
          } on DownloadException catch (e) {
            if (e.retryable || i == file.urls.length - 1) rethrow;
            have = part.existsSync() ? part.lengthSync() : 0;
          }
        }
      } finally {
        client.close(force: true);
      }
    }
    if (cancel?.isCancelled ?? false) throw const DownloadException('Paused');
    if (have != file.bytes) {
      throw DownloadException('Download incomplete (${file.name}: $have of ${file.bytes} bytes)');
    }

    final partPath = part.path;
    final digest = await Isolate.run(() => _sha256(partPath));
    if (digest != file.sha256) {
      await part.delete();
      throw DownloadException('${file.name} was damaged in transit. Please try again.');
    }
    if (dest.existsSync()) await dest.delete();
    await part.rename(dest.path);
  }

  Future<int> _fetch(
    HttpClient client,
    Uri start,
    ModelFile file,
    File part,
    int have,
    void Function(int) onProgress,
    DownloadCancel? cancel,
  ) async {
    var uri = start;
    HttpClientResponse? response;
    for (var hop = 0; hop <= _maxRedirects; hop++) {
      if (cancel?.isCancelled ?? false) return have;
      final HttpClientRequest req;
      try {
        req = await client.getUrl(uri);
      } on SocketException catch (e) {
        throw DownloadException('No connection (${e.message})');
      }
      cancel?._active = req;
      req.followRedirects = false;
      req.headers.set(HttpHeaders.userAgentHeader, 'JustEcho');
      req.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
      if (have > 0) req.headers.set(HttpHeaders.rangeHeader, 'bytes=$have-');
      try {
        response = await req.close();
      } on HttpException catch (e) {
        throw DownloadException(cancel?.isCancelled ?? false ? 'Paused' : e.message);
      } on SocketException catch (e) {
        throw DownloadException('Connection lost (${e.message})');
      }
      if (response.isRedirect) {
        final location = response.headers.value(HttpHeaders.locationHeader);
        await response.drain<void>();
        if (location == null) throw const DownloadException('Bad redirect');
        uri = uri.resolve(location);
        response = null;
        continue;
      }
      break;
    }
    if (response == null) throw const DownloadException('Too many redirects');

    final status = response.statusCode;
    if (status == HttpStatus.requestedRangeNotSatisfiable) {
      await response.drain<void>();
      // Either already complete, or the file changed upstream: start again.
      if (have == file.bytes) return have;
      await part.delete();
      throw const DownloadException('Server could not resume; restarting');
    }
    if (status != HttpStatus.ok && status != HttpStatus.partialContent) {
      await response.drain<void>();
      throw DownloadException('Server replied $status', retryable: status >= 500 || status == 429);
    }
    // 200 means the server ignored the Range header: start from zero.
    if (status == HttpStatus.ok) have = 0;
    final sink = part.openWrite(mode: have == 0 ? FileMode.write : FileMode.append);
    var lastReport = DateTime.now();
    try {
      await for (final chunk in response.timeout(_idleTimeout)) {
        if (cancel?.isCancelled ?? false) break;
        sink.add(chunk);
        have += chunk.length;
        if (have > file.bytes) throw const DownloadException('File is larger than expected', retryable: false);
        final now = DateTime.now();
        if (now.difference(lastReport).inMilliseconds >= 150) {
          lastReport = now;
          onProgress(have);
        }
      }
    } on TimeoutException {
      throw const DownloadException('The connection stalled');
    } on HttpException catch (e) {
      if (!(cancel?.isCancelled ?? false)) throw DownloadException(e.message);
    } on SocketException catch (e) {
      throw DownloadException('Connection lost (${e.message})');
    } finally {
      await sink.flush();
      await sink.close();
      cancel?._active = null;
    }
    onProgress(have);
    return have;
  }

  static Future<String> _sha256(String path) async {
    final digest = await sha256.bind(File(path).openRead()).first;
    return digest.toString();
  }
}
