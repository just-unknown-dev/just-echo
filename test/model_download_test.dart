import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_echo/services/analysis/asr/model_downloader.dart';
import 'package:just_echo/services/analysis/asr/speech_model_manager.dart';
import 'package:just_echo/services/analysis/asr/speech_model_manager_io.dart';
import 'package:just_echo/services/analysis/asr/speech_models.dart';
import 'package:path/path.dart' as p;

/// A file server with Range support that can misbehave on request.
class TestServer {
  TestServer(this.files);

  final Map<String, Uint8List> files;
  late final HttpServer _server;

  /// Drop the connection after this many body bytes (once per request).
  int? dropAfter;

  /// Answer ranged requests with the whole file (200).
  bool ignoreRange = false;

  /// Path -> status to return instead of the file.
  final failWith = <String, int>{};
  final requests = <String>[];
  final ranges = <String?>[];

  Future<void> start() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server.listen(_handle);
  }

  Uri url(String path) => Uri.parse('http://127.0.0.1:${_server.port}$path');

  Future<void> close() => _server.close(force: true);

  Future<void> _handle(HttpRequest req) async {
    final path = req.uri.path;
    requests.add(path);
    ranges.add(req.headers.value(HttpHeaders.rangeHeader));
    final res = req.response;
    if (path.startsWith('/redirect/')) {
      res.statusCode = HttpStatus.found;
      res.headers.set(HttpHeaders.locationHeader, '/files/${path.substring('/redirect/'.length)}');
      await res.close();
      return;
    }
    final status = failWith[path];
    if (status != null) {
      res.statusCode = status;
      await res.close();
      return;
    }
    final data = files[path.replaceFirst('/files/', '')];
    if (data == null) {
      res.statusCode = HttpStatus.notFound;
      await res.close();
      return;
    }
    var start = 0;
    String? contentRange;
    final range = req.headers.value(HttpHeaders.rangeHeader);
    if (range != null && !ignoreRange) {
      start = int.parse(RegExp(r'bytes=(\d+)-').firstMatch(range)!.group(1)!);
      if (start >= data.length) {
        res.statusCode = HttpStatus.requestedRangeNotSatisfiable;
        await res.close();
        return;
      }
      contentRange = 'bytes $start-${data.length - 1}/${data.length}';
    }
    final body = data.sublist(start);
    final drop = dropAfter;
    if (drop != null && drop < body.length) {
      // Promise the whole body, send part of it, then cut the connection.
      dropAfter = null;
      final socket = await res.detachSocket(writeHeaders: false);
      const crlf = '\r\n';
      socket.write('HTTP/1.1 ${contentRange == null ? '200 OK' : '206 Partial Content'}$crlf'
          'Content-Length: ${body.length}$crlf'
          '${contentRange == null ? '' : 'Content-Range: $contentRange$crlf'}'
          'Connection: close$crlf$crlf');
      socket.add(body.sublist(0, drop));
      await socket.flush();
      socket.destroy();
      return;
    }
    if (contentRange != null) {
      res.statusCode = HttpStatus.partialContent;
      res.headers.set(HttpHeaders.contentRangeHeader, contentRange);
    }
    res.contentLength = body.length;
    res.add(body);
    await res.close();
  }
}

Uint8List randomBytes(int n, int seed) {
  final r = Random(seed);
  return Uint8List.fromList([for (var i = 0; i < n; i++) r.nextInt(256)]);
}

ModelFile fileFor(TestServer s, String name, Uint8List data, {String prefix = '/files/'}) => ModelFile(
  name: name,
  urls: [s.url('$prefix$name').toString()],
  bytes: data.length,
  sha256: sha256.convert(data).toString(),
);

void main() {
  late Directory tmp;
  late TestServer server;
  final big = randomBytes(300000, 1);
  final small = randomBytes(1200, 2);

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('model_dl_');
    server = TestServer({'encoder.onnx': big, 'decoder.onnx': small, 'joiner.onnx': small, 'tokens.txt': small});
    await server.start();
  });

  tearDown(() async {
    await server.close();
    await tmp.delete(recursive: true);
  });

  group('ModelDownloader', () {
    test('downloads, verifies and follows redirects', () async {
      final f = fileFor(server, 'encoder.onnx', big, prefix: '/redirect/');
      final dest = File(p.join(tmp.path, 'encoder.onnx'));
      var last = 0;
      await ModelDownloader().download(f, dest, onProgress: (b) => last = b);
      expect(dest.readAsBytesSync(), big);
      expect(last, big.length);
      expect(File('${dest.path}.part').existsSync(), isFalse);
    });

    test('resumes from the partial file after the connection drops', () async {
      final f = fileFor(server, 'encoder.onnx', big);
      final dest = File(p.join(tmp.path, 'encoder.onnx'));
      server.dropAfter = 100000;
      await expectLater(
        ModelDownloader().download(f, dest, onProgress: (_) {}),
        throwsA(isA<DownloadException>().having((e) => e.retryable, 'retryable', isTrue)),
      );
      final part = File('${dest.path}.part');
      expect(part.lengthSync(), greaterThan(0));
      final kept = part.lengthSync();

      await ModelDownloader().download(f, dest, onProgress: (_) {});
      expect(dest.readAsBytesSync(), big);
      expect(server.ranges.last, 'bytes=$kept-');
    });

    test('starts over when the server ignores the Range header', () async {
      final f = fileFor(server, 'encoder.onnx', big);
      final dest = File(p.join(tmp.path, 'encoder.onnx'));
      File('${dest.path}.part').writeAsBytesSync(big.sublist(0, 5000));
      server.ignoreRange = true;
      await ModelDownloader().download(f, dest, onProgress: (_) {});
      expect(dest.readAsBytesSync(), big);
    });

    test('rejects a damaged file and deletes it', () async {
      final f = ModelFile(
        name: 'decoder.onnx',
        urls: [server.url('/files/decoder.onnx').toString()],
        bytes: small.length,
        sha256: '0' * 64,
      );
      final dest = File(p.join(tmp.path, 'decoder.onnx'));
      await expectLater(ModelDownloader().download(f, dest, onProgress: (_) {}), throwsA(isA<DownloadException>()));
      expect(dest.existsSync(), isFalse);
      expect(File('${dest.path}.part').existsSync(), isFalse);
    });

    test('can be paused and resumed', () async {
      final f = fileFor(server, 'encoder.onnx', big);
      final dest = File(p.join(tmp.path, 'encoder.onnx'));
      final cancel = DownloadCancel();
      server.dropAfter = null;
      cancel.cancel();
      await expectLater(
        ModelDownloader().download(f, dest, onProgress: (_) {}, cancel: cancel),
        throwsA(isA<DownloadException>()),
      );
      expect(dest.existsSync(), isFalse);
      await ModelDownloader().download(f, dest, onProgress: (_) {});
      expect(dest.readAsBytesSync(), big);
    });
  });

  group('SpeechModelManager', () {
    SpeechModelSpec spec() => SpeechModelSpec(
      id: 'test-v1',
      name: 'Test',
      kind: SpeechModelKind.nemoTransducer,
      encoder: fileFor(server, 'encoder.onnx', big),
      decoder: fileFor(server, 'decoder.onnx', small),
      joiner: fileFor(server, 'joiner.onnx', small),
      tokens: fileFor(server, 'tokens.txt', small),
      licence: 'test',
      credit: 'test',
      sourceUrl: 'https://example.com',
    );

    PlatformSpeechModelManager manager() => PlatformSpeechModelManager(
      spec(),
      baseDir: () async => tmp,
      retryDelay: const Duration(milliseconds: 10),
    );

    test('installs, survives a restart and can be removed', () async {
      final m = manager();
      await m.refresh();
      expect(m.status.value.phase, ModelPhase.absent);
      expect(m.status.value.totalBytes, big.length + 3 * small.length);

      final seen = <ModelPhase>{};
      m.status.addListener(() => seen.add(m.status.value.phase));
      await m.download();
      expect(seen, contains(ModelPhase.downloading));
      expect(m.status.value.phase, ModelPhase.installed);
      expect(m.installedDir, p.join(tmp.path, 'test-v1'));

      // A new app start sees it installed without downloading again.
      final again = manager();
      final before = server.requests.length;
      await again.refresh();
      expect(again.status.value.phase, ModelPhase.installed);
      expect(server.requests.length, before);

      await again.remove();
      expect(again.status.value.phase, ModelPhase.absent);
      expect(again.installedDir, isNull);
      expect(Directory(p.join(tmp.path, 'test-v1')).existsSync(), isFalse);
    });

    test('retries a dropped connection on its own', () async {
      server.dropAfter = 50000;
      final m = manager();
      await m.download();
      expect(m.status.value.phase, ModelPhase.installed);
    });

    test('pausing keeps the partial download for later', () async {
      final m = manager();
      final run = m.download();
      // Pause as soon as bytes start arriving.
      final sub = Completer<void>();
      m.status.addListener(() {
        if (m.status.value.phase == ModelPhase.downloading && !sub.isCompleted) sub.complete();
      });
      await sub.future;
      m.pause();
      await run;
      expect(m.status.value.phase, anyOf(ModelPhase.paused, ModelPhase.installed));
      if (m.status.value.phase == ModelPhase.paused) {
        final restarted = manager();
        await restarted.refresh();
        expect(restarted.status.value.phase, anyOf(ModelPhase.paused, ModelPhase.absent));
        await restarted.download();
        expect(restarted.status.value.phase, ModelPhase.installed);
      }
    });

    test('reports a missing file as a failure without retrying forever', () async {
      server.failWith['/files/joiner.onnx'] = HttpStatus.notFound;
      final m = manager();
      await m.download();
      expect(m.status.value.phase, ModelPhase.failed);
      expect(m.status.value.error, contains('404'));
      expect(m.installedDir, isNull);
      // What did arrive is kept for the next attempt.
      expect(m.status.value.receivedBytes, big.length + small.length);
    });

    test('unpacks an archive once, dropping the parts it does not need', () async {
      final archive = Archive()
        ..addFile(ArchiveFile.bytes('pack/model.onnx', big))
        ..addFile(ArchiveFile.string('pack/data/phontab', 'phonemes'))
        ..addFile(ArchiveFile.string('pack/zh/dict.txt', 'unused'));
      final bz2 = Uint8List.fromList(BZip2Encoder().encodeBytes(TarEncoder().encodeBytes(archive)));
      server.files['pack.tar.bz2'] = bz2;
      final file = fileFor(server, 'pack.tar.bz2', bz2);
      final packed = ModelFile(
        name: file.name,
        urls: file.urls,
        bytes: file.bytes,
        sha256: file.sha256,
        unpack: true,
        unneeded: const ['pack/zh'],
      );
      PlatformModelManager<_TestModel> manager() => PlatformModelManager(
        _TestModel([packed, fileFor(server, 'tokens.txt', small)]),
        folder: 'unused',
        baseDir: () async => tmp,
        retryDelay: const Duration(milliseconds: 10),
      );

      final m = manager();
      final unpackingSeen = Completer<void>();
      m.status.addListener(() {
        if (m.status.value.unpacking && !unpackingSeen.isCompleted) unpackingSeen.complete();
      });
      await m.download();
      expect(unpackingSeen.isCompleted, isTrue);
      expect(m.status.value.phase, ModelPhase.installed);
      final dir = m.installedDir!;
      expect(File(p.join(dir, 'pack', 'model.onnx')).readAsBytesSync(), big);
      expect(File(p.join(dir, 'pack', 'data', 'phontab')).readAsStringSync(), 'phonemes');
      expect(Directory(p.join(dir, 'pack', 'zh')).existsSync(), isFalse);
      expect(File(p.join(dir, 'pack.tar.bz2')).existsSync(), isFalse, reason: 'the archive is deleted');

      // A new app start sees it installed, with nothing to fetch or unpack.
      final again = manager();
      final before = server.requests.length;
      await again.refresh();
      expect(again.status.value.phase, ModelPhase.installed);
      expect(again.status.value.receivedBytes, bz2.length + small.length);
      await again.download();
      expect(server.requests.length, before);
    });

    test('clears out an older model version', () async {
      final old = Directory(p.join(tmp.path, 'test-v0'))..createSync(recursive: true);
      File(p.join(old.path, 'encoder.onnx')).writeAsStringSync('old');
      final m = manager();
      await m.refresh();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(old.existsSync(), isFalse);
    });
  });
}

class _TestModel implements DownloadableModel {
  _TestModel(this.files);

  @override
  final List<ModelFile> files;

  @override
  String get id => 'pack-v1';

  @override
  String get name => 'Test pack';

  @override
  int get totalBytes => files.fold(0, (sum, f) => sum + f.bytes);
}
