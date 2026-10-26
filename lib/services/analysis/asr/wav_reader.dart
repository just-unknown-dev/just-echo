import 'dart:math';
import 'dart:typed_data';

/// Mono audio as floats in -1..1.
class PcmAudio {
  const PcmAudio(this.samples, this.sampleRate);
  final Float32List samples;
  final int sampleRate;

  int get durationMs => sampleRate == 0 ? 0 : samples.length * 1000 ~/ sampleRate;

  /// Loudness every [intervalMs] on the recorder's 0..1 scale (RMS dBFS,
  /// with [floorDb] as 0), for analysing a file as if it had just been
  /// recorded.
  List<double> loudnessLevels({int intervalMs = 100, double floorDb = -60}) {
    final step = max(1, sampleRate * intervalMs ~/ 1000);
    return [
      for (var a = 0; a + step <= samples.length; a += step)
        () {
          var sum = 0.0;
          for (var i = a; i < a + step; i++) {
            sum += samples[i] * samples[i];
          }
          final rms = sqrt(sum / step);
          final db = rms <= 0 ? floorDb : 20 * log(rms) / ln10;
          return ((db - floorDb) / -floorDb).clamp(0.0, 1.0);
        }(),
    ];
  }

  /// Samples between [startMs] and [endMs] (clamped), as a view.
  Float32List slice(int startMs, int endMs) {
    final a = (startMs * sampleRate ~/ 1000).clamp(0, samples.length);
    final b = (endMs * sampleRate ~/ 1000).clamp(a, samples.length);
    return Float32List.sublistView(samples, a, b);
  }
}

/// Reads PCM WAV files: 8/16/24/32-bit integer or 32-bit float, any channel
/// count (mixed down to mono). Throws [FormatException] for anything else.
class WavReader {
  static PcmAudio decode(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    if (bytes.length < 12 || _tag(bytes, 0) != 'RIFF' || _tag(bytes, 8) != 'WAVE') {
      throw const FormatException('Not a WAV file');
    }
    int? format, channels, sampleRate, bits;
    var offset = 12;
    while (offset + 8 <= bytes.length) {
      final id = _tag(bytes, offset);
      var size = data.getUint32(offset + 4, Endian.little);
      final body = offset + 8;
      // Recorders that stop abruptly can leave a 0 or oversized data length.
      if (id == 'data' && (size == 0 || body + size > bytes.length)) size = bytes.length - body;
      if (id == 'fmt ') {
        format = data.getUint16(body, Endian.little);
        channels = data.getUint16(body + 2, Endian.little);
        sampleRate = data.getUint32(body + 4, Endian.little);
        bits = data.getUint16(body + 14, Endian.little);
        if (format == 0xFFFE && size >= 26) {
          // WAVE_FORMAT_EXTENSIBLE: the real format is the sub-format GUID's first 2 bytes.
          format = data.getUint16(body + 24, Endian.little);
        }
      } else if (id == 'data') {
        if (format == null || channels == null || sampleRate == null || bits == null) {
          throw const FormatException('WAV data before fmt chunk');
        }
        return PcmAudio(_samples(data, body, size, format, channels, bits), sampleRate);
      }
      offset = body + size + (size.isOdd ? 1 : 0);
    }
    throw const FormatException('WAV has no data chunk');
  }

  static String _tag(Uint8List b, int at) => String.fromCharCodes(b, at, at + 4);

  static Float32List _samples(ByteData d, int start, int size, int format, int channels, int bits) {
    if (channels < 1) throw const FormatException('WAV has no channels');
    final bytesPer = bits ~/ 8;
    final isFloat = format == 3;
    if (!(format == 1 || isFloat) || (isFloat && bits != 32) || !(bytesPer >= 1 && bytesPer <= 4)) {
      throw FormatException('Unsupported WAV encoding (format $format, $bits-bit)');
    }
    final frames = size ~/ (bytesPer * channels);
    final out = Float32List(frames);
    var p = start;
    for (var i = 0; i < frames; i++) {
      var sum = 0.0;
      for (var c = 0; c < channels; c++) {
        sum += _read(d, p, bytesPer, isFloat);
        p += bytesPer;
      }
      out[i] = sum / channels;
    }
    return out;
  }

  static double _read(ByteData d, int p, int bytesPer, bool isFloat) {
    if (isFloat) return d.getFloat32(p, Endian.little);
    switch (bytesPer) {
      case 1:
        return (d.getUint8(p) - 128) / 128.0;
      case 2:
        return d.getInt16(p, Endian.little) / 32768.0;
      case 3:
        var v = d.getUint8(p) | (d.getUint8(p + 1) << 8) | (d.getUint8(p + 2) << 16);
        if (v & 0x800000 != 0) v -= 0x1000000;
        return v / 8388608.0;
      default:
        return d.getInt32(p, Endian.little) / 2147483648.0;
    }
  }
}
